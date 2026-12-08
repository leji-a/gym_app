import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/validation_exception.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/repositories/routine_repository.dart';
import 'package:gym_app/repositories/workout_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_database.dart';

void main() {
  late Database db;
  late WorkoutRepository repository;
  late int workoutId;

  setUp(() async {
    db = await openTestDatabase();
    final routines = RoutineRepository(db);
    repository = WorkoutRepository(db);

    final routineId = await createRoutineWithExercises(routines);
    workoutId = (await repository.startFromRoutine(routineId)).id;
  });

  tearDown(() => db.close());

  test('agrega el ejercicio al final con una serie pendiente', () async {
    final id = await repository.addExercise(workoutId, '  Press banca ');

    final detail = (await repository.getWorkout(workoutId))!;
    expect(detail.exercises, hasLength(3));

    final added = detail.exercises.last;
    expect(added.id, id);
    expect(added.exercise.nameSnapshot, 'Press banca');
    expect(added.exercise.position, 2);
    expect(added.exercise.routineExerciseId, isNull);
    expect(added.sets, hasLength(1));
    expect(added.sets.single.status, SetStatus.pending);
    expect(added.sets.single.setNumber, 1);
  });

  test('guarda el nombre normalizado para agrupar en Progreso', () async {
    await repository.addExercise(workoutId, '  Press   BANCA ');

    final rows = await db.query(
      'workout_exercises',
      columns: ['name_normalized'],
      where: 'workout_id = ? AND routine_exercise_id IS NULL',
      whereArgs: [workoutId],
    );
    expect(rows.single['name_normalized'], 'press banca');
  });

  test('no modifica la rutina de origen', () async {
    await repository.addExercise(workoutId, 'Press banca');

    final rows = await db.query('routine_exercises');
    expect(rows, hasLength(2));
  });

  test('rechaza un nombre vacío', () async {
    expect(
      () => repository.addExercise(workoutId, '   '),
      throwsA(isA<ValidationException>()),
    );
  });

  test('una sesión completa vuelve a quedar incompleta', () async {
    final before = (await repository.getWorkout(workoutId))!;
    for (final exercise in before.exercises) {
      for (final set in exercise.sets) {
        await repository.updateSet(set.copyWith(status: SetStatus.completed));
      }
    }
    expect((await repository.getWorkout(workoutId))!.isComplete, isTrue);

    await repository.addExercise(workoutId, 'Press banca');

    expect((await repository.getWorkout(workoutId))!.isComplete, isFalse);
  });

  test('un ejercicio nuevo conserva el orden de los siguientes', () async {
    await repository.addExercise(workoutId, 'Uno');
    await repository.addExercise(workoutId, 'Dos');

    final names = (await repository.getWorkout(workoutId))!.exercises
        .map((e) => e.exercise.nameSnapshot)
        .toList();
    expect(names, ['Sentadillas', 'Plancha', 'Uno', 'Dos']);
  });
}
