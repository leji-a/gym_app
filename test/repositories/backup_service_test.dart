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

Future<int> count(Database db, String sql) async {
  return (await db.rawQuery(sql)).single['n'] as int;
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
  test('exportar solo rutinas incluye únicamente esas tablas', () async {
    final backup = decode(
      await sourceService.export(scope: BackupScope.routines, now: fixedNow),
    );

    expect(backup['scope'], 'routines');
    final tables = backup['tables'] as Map<String, dynamic>;
    expect(tables.keys.toSet(), {'routines', 'routine_exercises'});
    expect(rowsOf(backup, 'routine_exercises'), hasLength(2));
  });

  test('exportar solo entrenamientos incluye únicamente esas tablas', () async {
    final backup = decode(
      await sourceService.export(scope: BackupScope.workouts, now: fixedNow),
    );

    expect(backup['scope'], 'workouts');
    final tables = backup['tables'] as Map<String, dynamic>;
    expect(tables.keys.toSet(), {
      'workouts',
      'workout_exercises',
      'workout_sets',
    });
    expect(rowsOf(backup, 'workouts'), hasLength(2));
  });

  test(
    'inspect de un archivo parcial indica su alcance y su contenido',
    () async {
      final json = await sourceService.export(
        scope: BackupScope.workouts,
        now: fixedNow,
      );

      final summary = await targetService.inspect(json);

      expect(summary.scope, BackupScope.workouts);
      expect(summary.workouts, 2);
      expect(summary.routines, 0);
    },
  );

  test('importar solo rutinas no toca los entrenamientos', () async {
    await RoutineRepository(target).createRoutine('Extra');
    expect((await targetService.currentSummary()).routines, 2);
    final json = await sourceService.export(
      scope: BackupScope.routines,
      now: fixedNow,
    );

    await targetService.restore(json);

    final summary = await targetService.currentSummary();
    expect(summary.routines, 1);
    expect(summary.count('routine_exercises'), 2);
    expect(summary.workouts, 3);
    expect(summary.count('workout_sets'), 15);
    // Los entrenamientos quedan sin vínculo con las rutinas, pero intactos.
    expect(
      await count(
        target,
        'SELECT COUNT(*) AS n FROM workouts WHERE routine_id IS NOT NULL',
      ),
      0,
    );
    expect(
      await count(
        target,
        'SELECT COUNT(*) AS n FROM workout_exercises '
        'WHERE routine_exercise_id IS NOT NULL',
      ),
      0,
    );
    expect(await target.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });

  test('importar solo entrenamientos no toca las rutinas', () async {
    final json = await sourceService.export(
      scope: BackupScope.workouts,
      now: fixedNow,
    );

    await targetService.restore(json);

    final summary = await targetService.currentSummary();
    expect(summary.workouts, 2);
    expect(summary.count('workout_sets'), 10);
    expect(summary.routines, 1);
    expect(summary.count('routine_exercises'), 2);
    expect(
      await count(
        target,
        'SELECT COUNT(*) AS n FROM workouts WHERE routine_id IS NOT NULL',
      ),
      0,
    );
    expect(await target.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });

  test('un archivo parcial con tablas de más se rechaza', () async {
    final backup = decode(
      await sourceService.export(scope: BackupScope.routines, now: fixedNow),
    );
    (backup['tables'] as Map<String, dynamic>)['workouts'] = <dynamic>[];

    await expectLater(
      targetService.inspect(jsonEncode(backup)),
      throwsA(isA<BackupException>()),
    );
  });

  test(
    'un archivo sin "scope" (copia anterior) cuenta como completo',
    () async {
      final backup = decode(await sourceService.export(now: fixedNow));
      backup.remove('scope');
      final json = jsonEncode(backup);

      expect((await targetService.inspect(json)).scope, BackupScope.all);

      await targetService.restore(json);
      expect((await targetService.currentSummary()).workouts, 2);
    },
  );

  test('si falla una importación parcial, los datos quedan intactos', () async {
    final backup = decode(
      await sourceService.export(scope: BackupScope.routines, now: fixedNow),
    );
    final routines = rowsOf(backup, 'routines');
    routines.add(routines.first);
    final before = await targetService.export(now: fixedNow);

    await expectLater(
      targetService.restore(jsonEncode(backup)),
      throwsA(isA<BackupException>()),
    );

    expect(await targetService.export(now: fixedNow), before);
  });

  test('backupFileName indica el alcance de la copia', () {
    expect(
      backupFileName(fixedNow, scope: BackupScope.routines),
      'gym_app_rutinas_2026-12-08_0104.json',
    );
    expect(
      backupFileName(fixedNow, scope: BackupScope.workouts),
      'gym_app_entrenamientos_2026-12-08_0104.json',
    );
  });

  test('backupFileName arma el nombre con fecha y hora', () {
    expect(backupFileName(fixedNow), 'gym_app_2026-12-08_0104.json');
  });
}
