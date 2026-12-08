import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/repositories/backup_service.dart';
import 'package:gym_app/repositories/routine_repository.dart';
import 'package:gym_app/repositories/workout_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_database.dart';

final fixedNow = DateTime(2026, 12, 8, 1, 4);

/// Una base con la rutina de prueba y [workouts] entrenamientos iniciados.
Future<Database> databaseWithWorkouts(int workouts) async {
  final db = await openTestDatabase();
  final routineId = await createRoutineWithExercises(RoutineRepository(db));
  final repository = WorkoutRepository(db);
  for (var i = 0; i < workouts; i++) {
    await repository.startFromRoutine(routineId);
  }
  return db;
}

Map<String, dynamic> decode(String json) {
  return jsonDecode(json) as Map<String, dynamic>;
}

List<dynamic> rowsOf(Map<String, dynamic> backup, String table) {
  return (backup['tables'] as Map<String, dynamic>)[table] as List<dynamic>;
}

void main() {
  late Database source; // 2 entrenamientos
  late Database target; // 3 entrenamientos
  late BackupService sourceService;
  late BackupService targetService;

  setUp(() async {
    source = await databaseWithWorkouts(2);
    target = await databaseWithWorkouts(3);
    sourceService = BackupService(source);
    targetService = BackupService(target);
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  test('exportar incluye el formato, la versión y todas las tablas', () async {
    final backup = decode(await sourceService.export(now: fixedNow));

    expect(backup['format'], 'gym_app_backup');
    expect(backup['formatVersion'], 1);
    expect(rowsOf(backup, 'workouts'), hasLength(2));
    expect(rowsOf(backup, 'workout_exercises'), hasLength(4));
    expect(rowsOf(backup, 'workout_sets'), hasLength(10));
  });

  test(
    'exportar de una base e importar en otra deja datos idénticos',
    () async {
      final json = await sourceService.export(now: fixedNow);

      await targetService.restore(json);

      // La base destino tenía 3 entrenamientos distintos: ahora es una copia
      // exacta de la de origen.
      expect(await targetService.export(now: fixedNow), json);
    },
  );

  test('inspect cuenta las filas y la fecha sin tocar nada', () async {
    final json = await sourceService.export(now: fixedNow);

    final summary = await targetService.inspect(json);

    expect(summary.workouts, 2);
    expect(summary.count('workout_sets'), 10);
    expect(summary.exportedAt, fixedNow);
    expect((await targetService.currentSummary()).workouts, 3);
  });

  test('currentSummary cuenta lo que hay guardado', () async {
    final summary = await targetService.currentSummary();

    expect(summary.workouts, 3);
    expect(summary.count('workout_sets'), 15);
  });

  test('rechaza un archivo que no es JSON', () async {
    await expectLater(
      sourceService.inspect('esto no es json'),
      throwsA(isA<BackupException>()),
    );
  });

  test('rechaza un JSON que no es una copia de la app', () async {
    await expectLater(
      sourceService.inspect('{"format": "otra_cosa"}'),
      throwsA(isA<BackupException>()),
    );
  });

  test('rechaza una copia a la que le falta una tabla', () async {
    final backup = decode(await sourceService.export(now: fixedNow));
    (backup['tables'] as Map<String, dynamic>).remove('workouts');

    await expectLater(
      sourceService.inspect(jsonEncode(backup)),
      throwsA(isA<BackupException>()),
    );
  });

  test('rechaza una copia con una columna desconocida', () async {
    final backup = decode(await sourceService.export(now: fixedNow));
    (rowsOf(backup, 'workouts').first as Map<String, dynamic>)['inventada'] = 1;

    await expectLater(
      sourceService.inspect(jsonEncode(backup)),
      throwsA(isA<BackupException>()),
    );
  });

  test('rechaza una copia de una versión de base más nueva', () async {
    final backup = decode(await sourceService.export(now: fixedNow));
    backup['dbVersion'] = await source.getVersion() + 1;

    await expectLater(
      sourceService.inspect(jsonEncode(backup)),
      throwsA(isA<BackupException>()),
    );
  });

  test(
    'una copia con referencias rotas no se importa y no cambia nada',
    () async {
      final backup = decode(await sourceService.export(now: fixedNow));
      // Sin entrenamientos, sus ejercicios y series quedan huérfanos.
      (backup['tables'] as Map<String, dynamic>)['workouts'] = <dynamic>[];

      await expectLater(
        targetService.restore(jsonEncode(backup)),
        throwsA(isA<BackupException>()),
      );

      expect((await targetService.currentSummary()).workouts, 3);
    },
  );

  test(
    'si falla a mitad de la importación, los datos quedan intactos',
    () async {
      final backup = decode(await sourceService.export(now: fixedNow));
      // Una fila repetida viola la clave primaria al insertarla.
      final workouts = rowsOf(backup, 'workouts');
      workouts.add(workouts.first);
      final before = await targetService.export(now: fixedNow);

      await expectLater(
        targetService.restore(jsonEncode(backup)),
        throwsA(isA<BackupException>()),
      );

      expect(await targetService.export(now: fixedNow), before);
    },
  );

  test('backupFileName arma el nombre con fecha y hora', () {
    expect(backupFileName(fixedNow), 'gym_app_2026-12-08_0104.json');
  });
}
