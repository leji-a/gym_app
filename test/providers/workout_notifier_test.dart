import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/validation_exception.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/providers/database_provider.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/repositories/routine_repository.dart';
import 'package:gym_app/repositories/workout_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_database.dart';

void main() {
  late Database db;
  late WorkoutRepository repository;
  late ProviderContainer container;
  late int workoutId;

  setUp(() async {
    db = await openTestDatabase();
    final routineId = await createRoutineWithExercises(RoutineRepository(db));
    repository = WorkoutRepository(db);
    workoutId = (await repository.startFromRoutine(routineId)).id;
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('carga el entrenamiento guardado', () async {
    final detail = await container.read(workoutProvider(workoutId).future);

    expect(detail.workout.routineNameSnapshot, 'Piernas');
    expect(detail.exercises, hasLength(2));
    expect(detail.totalSets, 5);
  });

  test('marcar una serie se ve al instante y queda guardado', () async {
    final detail = await container.read(workoutProvider(workoutId).future);
    final notifier = container.read(workoutProvider(workoutId).notifier);
    final setId = detail.exercises.first.sets.first.id!;

    await notifier.setSetStatus(setId, SetStatus.completed);

    expect(
      container.read(workoutProvider(workoutId)).requireValue.completedSets,
      1,
    );
    final saved = await repository.getWorkout(workoutId);
    expect(saved!.completedSets, 1);
  });

  test('mover un ejercicio cambia el estado y se guarda', () async {
    await container.read(workoutProvider(workoutId).future);
    final notifier = container.read(workoutProvider(workoutId).notifier);

    await notifier.moveExercise(0, 1);

    final names = container
        .read(workoutProvider(workoutId))
        .requireValue
        .exercises
        .map((e) => e.exercise.nameSnapshot);
    expect(names, ['Plancha', 'Sentadillas']);

    final saved = await repository.getWorkout(workoutId);
    expect(saved!.exercises.map((e) => e.exercise.nameSnapshot), [
      'Plancha',
      'Sentadillas',
    ]);
  });

  test('un cambio inválido se revierte a lo guardado', () async {
    final detail = await container.read(workoutProvider(workoutId).future);
    final notifier = container.read(workoutProvider(workoutId).notifier);
    final first = detail.exercises.first.sets.first;

    await expectLater(
      notifier.updateSet(first.copyWith(actualReps: () => -1)),
      throwsA(isA<ValidationException>()),
    );

    final shown = container
        .read(workoutProvider(workoutId))
        .requireValue
        .exercises
        .first
        .sets
        .first;
    expect(shown.actualReps, 5);
  });

  test('agregar una serie vuelve a leer el estado real', () async {
    final detail = await container.read(workoutProvider(workoutId).future);
    final notifier = container.read(workoutProvider(workoutId).notifier);

    await notifier.addSet(detail.exercises.first.id);

    final shown = container.read(workoutProvider(workoutId)).requireValue;
    expect(shown.exercises.first.sets, hasLength(4));
    expect(shown.exercises.first.sets.last.setNumber, 4);
  });

  test('la lista de incompletas se actualiza al completar la sesión', () async {
    final before = await container.read(incompleteWorkoutsProvider.future);
    expect(before, hasLength(1));

    final detail = await container.read(workoutProvider(workoutId).future);
    final notifier = container.read(workoutProvider(workoutId).notifier);
    for (final exercise in detail.exercises) {
      for (final set in exercise.sets) {
        await notifier.setSetStatus(set.id!, SetStatus.completed);
      }
    }

    final after = await container.read(incompleteWorkoutsProvider.future);
    expect(after, isEmpty);
  });
}
