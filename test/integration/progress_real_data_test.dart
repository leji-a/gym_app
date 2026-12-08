import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/progress_calculator.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/exercise_progress.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/providers/database_provider.dart';
import 'package:gym_app/providers/progress_provider.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/repositories/routine_repository.dart';
import 'package:gym_app/repositories/workout_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_database.dart';

/// Pone [statuses] a las primeras series del ejercicio [name], con los
/// valores indicados.
Future<void> setSets(
  WorkoutRepository repository,
  WorkoutDetail workout,
  String name, {
  required List<SetStatus> statuses,
  double? weight,
  int? reps,
  int? seconds,
}) async {
  final exercise = workout.exercises.firstWhere(
    (e) => e.exercise.nameSnapshot == name,
  );
  for (var i = 0; i < statuses.length; i++) {
    await repository.updateSet(
      exercise.sets[i].copyWith(
        status: statuses[i],
        actualWeightKg: () => weight,
        actualReps: () => reps,
        actualDurationSeconds: () => seconds,
      ),
    );
  }
}

void main() {
  late Database db;
  late ProviderContainer container;
  late WorkoutRepository repository;
  late int routineId;

  setUp(() async {
    db = await openTestDatabase();
    routineId = await createRoutineWithExercises(RoutineRepository(db));
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    repository = container.read(workoutRepositoryProvider);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  const done = SetStatus.completed;

  test(
    'solo las series hechas llegan al progreso; omitidas y pendientes no',
    () async {
      final first = await repository.startFromRoutine(routineId);
      final second = await repository.startFromRoutine(routineId);

      // Primera sesión: 2 series hechas y 1 omitida de sentadillas; la plancha
      // queda pendiente.
      await setSets(
        repository,
        first,
        'Sentadillas',
        statuses: [done, done, SetStatus.skipped],
        weight: 50,
        reps: 5,
      );
      // Segunda sesión: todo hecho.
      await setSets(
        repository,
        second,
        'Sentadillas',
        statuses: [done, done, done],
        weight: 60,
        reps: 5,
      );
      await setSets(
        repository,
        second,
        'Plancha',
        statuses: [done, done],
        seconds: 50,
      );

      final histories = await container.read(exerciseHistoriesProvider.future);

      final squats = histories.singleWhere((h) => h.name == 'Sentadillas');
      final squatVariant = squats.variants.single;
      expect(squatVariant.sessions.map((s) => s.sets.length), [2, 3]);
      expect(
        seriesFor(squatVariant, ProgressMetric.maxWeight).map((p) => p.value),
        [50, 60],
      );

      // La plancha solo se hizo en la segunda sesión: la primera, pendiente,
      // no cuenta.
      final plank = histories.singleWhere((h) => h.name == 'Plancha');
      expect(plank.sessionCount, 1);
      expect(availableMetrics(plank.variants.single), [
        ProgressMetric.totalDuration,
        ProgressMetric.longestDuration,
      ]);
      expect(
        seriesFor(
          plank.variants.single,
          ProgressMetric.totalDuration,
        ).single.value,
        100,
      );
    },
  );

  test(
    'editar el valor de una serie ya hecha se refleja en el progreso',
    () async {
      final workout = await repository.startFromRoutine(routineId);
      await setSets(
        repository,
        workout,
        'Sentadillas',
        statuses: [done, done, done],
        weight: 60,
        reps: 5,
      );

      List<double> maxWeights(List<ExerciseHistory> histories) {
        final squats = histories.singleWhere((h) => h.name == 'Sentadillas');
        return [
          for (final p in seriesFor(
            squats.variants.single,
            ProgressMetric.maxWeight,
          ))
            p.value,
        ];
      }

      expect(
        maxWeights(await container.read(exerciseHistoriesProvider.future)),
        [60],
      );

      // Cambia solo un peso (las cantidades de series no cambian): la caché lo
      // detecta por la fecha de modificación.
      await Future<void>.delayed(const Duration(milliseconds: 5));
      final reloaded = (await repository.getWorkout(workout.id))!;
      final set = reloaded.exercises
          .firstWhere((e) => e.exercise.nameSnapshot == 'Sentadillas')
          .sets
          .first;
      await repository.updateSet(set.copyWith(actualWeightKg: () => 62.5));
      container.invalidate(workoutSummariesProvider);

      expect(
        maxWeights(await container.read(exerciseHistoriesProvider.future)),
        [62.5],
      );
    },
  );

  test('una sesión eliminada desaparece del progreso', () async {
    final first = await repository.startFromRoutine(routineId);
    final second = await repository.startFromRoutine(routineId);
    for (final workout in [first, second]) {
      await setSets(
        repository,
        workout,
        'Sentadillas',
        statuses: [done, done, done],
        weight: 55,
        reps: 5,
      );
    }

    var histories = await container.read(exerciseHistoriesProvider.future);
    expect(histories.single.sessionCount, 2);

    await repository.deleteWorkout(first.id);
    container.invalidate(workoutSummariesProvider);

    histories = await container.read(exerciseHistoriesProvider.future);
    expect(histories.single.sessionCount, 1);
  });
}
