import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/progress_calculator.dart';
import 'package:gym_app/models/exercise_progress.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:gym_app/providers/workout_providers.dart';

/// Un entrenamiento ya leído de la base, junto con la "firma" que tenía
/// cuando se leyó. Si la firma cambia, hay que volver a leerlo.
class CachedWorkout {
  const CachedWorkout(this.signature, this.detail);

  final Object signature;
  final WorkoutDetail detail;
}

/// Devuelve el detalle de todos los entrenamientos de [summaries].
///
/// Para no releer toda la base cada vez que se toca una serie, solo se piden
/// ([fetch]) los entrenamientos nuevos o cuya firma cambió; el resto sale de
/// [cache]. Los que ya no están en [summaries] se olvidan.
Future<List<WorkoutDetail>> loadWorkoutDetails({
  required List<WorkoutSummary> summaries,
  required Future<WorkoutDetail?> Function(int workoutId) fetch,
  required Map<int, CachedWorkout> cache,
}) async {
  final currentIds = {for (final s in summaries) s.workout.id!};
  cache.removeWhere((id, _) => !currentIds.contains(id));

  final details = <WorkoutDetail>[];
  for (final summary in summaries) {
    final id = summary.workout.id!;
    final signature = (
      summary.workout.lastModifiedAt,
      summary.totalSets,
      summary.completedSets,
      summary.skippedSets,
    );

    final cached = cache[id];
    if (cached != null && cached.signature == signature) {
      details.add(cached.detail);
      continue;
    }

    final detail = await fetch(id);
    if (detail == null) {
      cache.remove(id);
      continue;
    }
    cache[id] = CachedWorkout(signature, detail);
    details.add(detail);
  }
  return details;
}

/// Caché de entrenamientos leídos (vive mientras viva la app).
final progressCacheProvider = Provider<Map<int, CachedWorkout>>((ref) => {});

/// Historial de todos los ejercicios, listo para graficar.
class ExerciseHistoriesNotifier extends AsyncNotifier<List<ExerciseHistory>> {
  @override
  Future<List<ExerciseHistory>> build() async {
    final repository = ref.watch(workoutRepositoryProvider);
    final summaries = await ref.watch(workoutSummariesProvider.future);

    final details = await loadWorkoutDetails(
      summaries: summaries,
      fetch: repository.getWorkout,
      cache: ref.read(progressCacheProvider),
    );
    return buildExerciseHistories(details.expand(entriesFromWorkout));
  }

  /// Descarta la caché y vuelve a leer todo desde la base.
  void refresh() {
    ref.read(progressCacheProvider).clear();
    ref.invalidateSelf();
  }
}

final exerciseHistoriesProvider =
    AsyncNotifierProvider<ExerciseHistoriesNotifier, List<ExerciseHistory>>(
      ExerciseHistoriesNotifier.new,
    );
