import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/database/app_database.dart';
import 'package:gym_app/database/migrations.dart';
import 'package:gym_app/models/enums.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

void main() {
  // Prepara SQLite para ejecutarse en tu PC (no en el teléfono).
  setUpAll(sqfliteFfiInit);

  late Database db;
  final now = DateTime(2026, 12, 5).millisecondsSinceEpoch;

  setUp(() async {
    db = await AppDatabase.open(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> insertRoutine({String name = 'Piernas'}) {
    return db.insert('routines', {
      'name': name,
      'created_at': now,
      'updated_at': now,
      'position': 0,
    });
  }

  Future<int> insertRoutineExercise(
    int routineId, {
    String name = 'Sentadillas',
  }) {
    return db.insert('routine_exercises', {
      'routine_id': routineId,
      'name': name,
      'position': 0,
      'measurement_type': 'reps',
      'target_sets': 4,
      'target_reps': 6,
    });
  }

  Future<int> insertWorkout({int? routineId, int sequence = 1}) {
    return db.insert('workouts', {
      'routine_id': routineId,
      'routine_name_snapshot': 'Piernas',
      'sequence_number': sequence,
      'started_at': now,
      'last_modified_at': now,
    });
  }

  Future<int> insertWorkoutExercise(
    int workoutId, {
    int? routineExerciseId,
    String name = 'Sentadillas',
  }) {
    return db.insert('workout_exercises', {
      'workout_id': workoutId,
      'routine_exercise_id': routineExerciseId,
      'name_snapshot': name,
      'name_normalized': name.toLowerCase(),
      'position': 0,
      'measurement_type_snapshot': 'reps',
      'target_sets': 4,
      'target_reps': 6,
    });
  }

  Future<int> insertWorkoutSet(int workoutExerciseId, {int setNumber = 1}) {
    return db.insert('workout_sets', {
      'workout_exercise_id': workoutExerciseId,
      'set_number': setNumber,
    });
  }

  Future<int> count(String table) async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS total FROM $table');
    return Sqflite.firstIntValue(rows)!;
  }

  group('esquema', () {
    test('crea todas las tablas en la versión más reciente', () async {
      final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final names = rows.map((row) => row['name'] as String).toSet();

      expect(
        names,
        containsAll([
          'routines',
          'routine_exercises',
          'workouts',
          'workout_exercises',
          'workout_sets',
        ]),
      );
      expect(await db.getVersion(), appMigrations.last.version);
    });

    test('activa las claves foráneas', () async {
      final rows = await db.rawQuery('PRAGMA foreign_keys');

      expect(rows.first.values.first, 1);
    });

    test('las migraciones están numeradas de forma consecutiva', () {
      for (var i = 0; i < appMigrations.length; i++) {
        expect(appMigrations[i].version, i + 1);
      }
    });
  });

  group('restricciones', () {
    test('rechaza un tipo de medición inválido', () async {
      final routineId = await insertRoutine();

      await expectLater(
        db.insert('routine_exercises', {
          'routine_id': routineId,
          'name': 'Sentadillas',
          'position': 0,
          'measurement_type': 'volumen',
          'target_sets': 4,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('rechaza ejercicios de una rutina inexistente', () async {
      await expectLater(
        insertRoutineExercise(999),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('rechaza nombres vacíos', () async {
      await expectLater(
        insertRoutine(name: '   '),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('rechaza dos series con el mismo número en un ejercicio', () async {
      final workoutId = await insertWorkout();
      final exerciseId = await insertWorkoutExercise(workoutId);
      await insertWorkoutSet(exerciseId, setNumber: 1);

      await expectLater(
        insertWorkoutSet(exerciseId, setNumber: 1),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('rechaza números de entrenamiento repetidos', () async {
      await insertWorkout(sequence: 1);

      await expectLater(
        insertWorkout(sequence: 1),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('acepta todos los valores de los enums de la aplicación', () async {
      final routineId = await insertRoutine();
      var position = 0;

      for (final type in MeasurementType.values) {
        for (final weightMode in WeightMode.values) {
          for (final sideMode in SideMode.values) {
            await db.insert('routine_exercises', {
              'routine_id': routineId,
              'name': 'Ejercicio $position',
              'position': position++,
              'measurement_type': type.dbValue,
              'target_sets': 3,
              'weight_mode': weightMode.dbValue,
              'side_mode': sideMode.dbValue,
            });
          }
        }
      }

      final workoutId = await insertWorkout();
      final exerciseId = await insertWorkoutExercise(workoutId);
      var setNumber = 1;
      for (final status in SetStatus.values) {
        await db.insert('workout_sets', {
          'workout_exercise_id': exerciseId,
          'set_number': setNumber++,
          'status': status.dbValue,
        });
      }

      expect(
        await count('routine_exercises'),
        MeasurementType.values.length *
            WeightMode.values.length *
            SideMode.values.length,
      );
      expect(await count('workout_sets'), SetStatus.values.length);
    });
  });

  group('independencia entre rutinas y entrenamientos', () {
    test('borrar una rutina conserva las sesiones y sus datos', () async {
      final routineId = await insertRoutine();
      final routineExerciseId = await insertRoutineExercise(routineId);
      final workoutId = await insertWorkout(routineId: routineId);
      final exerciseId = await insertWorkoutExercise(
        workoutId,
        routineExerciseId: routineExerciseId,
      );
      await insertWorkoutSet(exerciseId);

      await db.delete('routines', where: 'id = ?', whereArgs: [routineId]);

      expect(await count('routine_exercises'), 0);

      final workout = (await db.query('workouts')).single;
      expect(workout['routine_id'], isNull);
      expect(workout['routine_name_snapshot'], 'Piernas');

      final exercise = (await db.query('workout_exercises')).single;
      expect(exercise['routine_exercise_id'], isNull);
      expect(exercise['name_snapshot'], 'Sentadillas');

      expect(await count('workout_sets'), 1);
    });

    test('modificar una rutina no cambia las sesiones ya iniciadas', () async {
      final routineId = await insertRoutine();
      final routineExerciseId = await insertRoutineExercise(routineId);
      final workoutId = await insertWorkout(routineId: routineId);
      await insertWorkoutExercise(
        workoutId,
        routineExerciseId: routineExerciseId,
      );

      await db.update(
        'routines',
        {'name': 'Piernas v2'},
        where: 'id = ?',
        whereArgs: [routineId],
      );
      await db.update(
        'routine_exercises',
        {'name': 'Sentadilla frontal', 'target_sets': 6},
        where: 'id = ?',
        whereArgs: [routineExerciseId],
      );

      final workout = (await db.query('workouts')).single;
      expect(workout['routine_name_snapshot'], 'Piernas');

      final exercise = (await db.query('workout_exercises')).single;
      expect(exercise['name_snapshot'], 'Sentadillas');
      expect(exercise['target_sets'], 4);
    });

    test('borrar una sesión elimina sus ejercicios y series', () async {
      final workoutId = await insertWorkout();
      final exerciseId = await insertWorkoutExercise(workoutId);
      await insertWorkoutSet(exerciseId, setNumber: 1);
      await insertWorkoutSet(exerciseId, setNumber: 2);

      await db.delete('workouts', where: 'id = ?', whereArgs: [workoutId]);

      expect(await count('workout_exercises'), 0);
      expect(await count('workout_sets'), 0);
    });
  });

  group('migraciones', () {
    test('actualiza una base existente conservando los datos', () async {
      final dir = Directory.systemTemp.createTempSync('gym_app_test_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final path = p.join(dir.path, 'test.db');

      // Se crea una base en versión 1 y se guarda un dato.
      final first = await AppDatabase.open(
        path: path,
        factory: databaseFactoryFfi,
        migrations: [migrationV1],
      );
      await first.insert('routines', {
        'name': 'Espalda',
        'created_at': now,
        'updated_at': now,
        'position': 0,
      });
      expect(await first.getVersion(), 1);
      await first.close();

      // Se vuelve a abrir con una migración nueva (versión 2).
      const migrationV2 = Migration(2, [
        'ALTER TABLE routines ADD COLUMN color TEXT',
      ]);
      final second = await AppDatabase.open(
        path: path,
        factory: databaseFactoryFfi,
        migrations: [migrationV1, migrationV2],
      );

      expect(await second.getVersion(), 2);
      final rows = await second.query('routines');
      expect(rows.single['name'], 'Espalda');
      expect(rows.single.containsKey('color'), isTrue);
      await second.close();
    });
  });
}
