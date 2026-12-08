import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/repositories/routine_repository.dart';
import 'package:gym_app/repositories/workout_repository.dart';
import 'package:sqflite/sqflite.dart';

import '../helpers/test_database.dart';

void main() {
  late Database db;
  late RoutineRepository routines;
  late WorkoutRepository workouts;
  late int routineId;

  setUp(() async {
    db = await openTestDatabase();
    routines = RoutineRepository(db);
    workouts = WorkoutRepository(db);
    routineId = await createRoutineWithExercises(routines);
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> count(String table) async {
    return Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $table'),
    )!;
  }

  test(
    'eliminar borra la sesión con sus ejercicios y series, y nada más',
    () async {
      final first = await workouts.startFromRoutine(routineId);
      final second = await workouts.startFromRoutine(routineId);

      await workouts.deleteWorkout(first.id);

      expect(await workouts.getWorkout(first.id), isNull);
      expect(await workouts.getWorkout(second.id), isNotNull);
      expect(await count('workouts'), 1);
      expect(await count('workout_exercises'), 2);
      expect(await count('workout_sets'), 5);
    },
  );

  test('eliminar una sesión no modifica la rutina', () async {
    final workout = await workouts.startFromRoutine(routineId);

    await workouts.deleteWorkout(workout.id);

    final routine = (await routines.getAll()).single;
    expect(routine.routine.name, 'Piernas');
    expect(routine.exercises, hasLength(2));
  });

  test('el número de la última sesión eliminada se vuelve a usar', () async {
    await workouts.startFromRoutine(routineId);
    final second = await workouts.startFromRoutine(routineId);
    expect(second.workout.sequenceNumber, 2);

    await workouts.deleteWorkout(second.id);
    final replacement = await workouts.startFromRoutine(routineId);

    expect(replacement.workout.sequenceNumber, 2);
  });
}
