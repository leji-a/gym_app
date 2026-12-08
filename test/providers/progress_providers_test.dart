import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:gym_app/providers/database_provider.dart';
import 'package:gym_app/providers/progress_provider.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/repositories/routine_repository.dart';

import '../helpers/fake_workout_repository.dart';
import '../helpers/test_database.dart';

WorkoutSummary summary(int id, {int completed = 1}) {
  final date = DateTime(2026, 12, id);
  return WorkoutSummary(
    workout: Workout(
      id: id,
      routineNameSnapshot: 'Rutina',
      sequenceNumber: id,
      startedAt: date,
      lastModifiedAt: date,
    ),
    totalSets: 3,
    completedSets: completed,
    skippedSets: 0,
  );
}

void main() {
  group('loadWorkoutDetails', () {
    late Map<int, CachedWorkout> cache;
    late int fetches;

    Future<WorkoutDetail?> fetch(int id) async {
      fetches++;
      return buildWorkout([
        buildExercise(1, 'Remo', [SetStatus.completed]),
      ]);
    }

    setUp(() {
      cache = {};
      fetches = 0;
    });

    test('lee cada entrenamiento una sola vez mientras no cambie', () async {
      final summaries = [summary(1), summary(2)];

      final first = await loadWorkoutDetails(
        summaries: summaries,
        fetch: fetch,
        cache: cache,
      );
      await loadWorkoutDetails(
        summaries: summaries,
        fetch: fetch,
        cache: cache,
      );

      expect(first, hasLength(2));
      expect(fetches, 2);
    });

    test('vuelve a leer solo el entrenamiento que cambió', () async {
      await loadWorkoutDetails(
        summaries: [summary(1), summary(2)],
        fetch: fetch,
        cache: cache,
      );

      await loadWorkoutDetails(
        summaries: [summary(1), summary(2, completed: 2)],
        fetch: fetch,
        cache: cache,
      );

      expect(fetches, 3);
    });

    test('olvida los entrenamientos eliminados', () async {
      await loadWorkoutDetails(
        summaries: [summary(1), summary(2)],
        fetch: fetch,
        cache: cache,
      );

      await loadWorkoutDetails(
        summaries: [summary(1)],
        fetch: fetch,
        cache: cache,
      );

      expect(cache.keys, [1]);
    });

    test('omite un entrenamiento que ya no existe', () async {
      final details = await loadWorkoutDetails(
        summaries: [summary(1)],
        fetch: (id) async => null,
        cache: cache,
      );

      expect(details, isEmpty);
      expect(cache, isEmpty);
    });
  });

  group('exerciseHistoriesProvider', () {
    test('arma el historial a partir de los entrenamientos', () async {
      final repository = FakeWorkoutRepository(
        buildWorkout([
          buildExercise(1, 'Remo', [SetStatus.completed, SetStatus.pending]),
        ]),
      );
      final container = ProviderContainer(
        overrides: [workoutRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final histories = await container.read(exerciseHistoriesProvider.future);

      expect(histories.single.name, 'Remo');
      final session = histories.single.variants.single.sessions.single;
      expect(session.sets, hasLength(1));
      expect(session.sets.single.reps, 10);
    });

    test('con una base real, las series pendientes no cuentan', () async {
      final db = await openTestDatabase();
      addTearDown(db.close);
      final routineId = await createRoutineWithExercises(RoutineRepository(db));
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      await container
          .read(workoutRepositoryProvider)
          .startFromRoutine(routineId);
      final histories = await container.read(exerciseHistoriesProvider.future);

      expect(histories, isEmpty);
    });
  });
}
