import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/models/workout_set.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:gym_app/providers/database_provider.dart';
import 'package:gym_app/providers/exercise_settings_provider.dart';
import 'package:gym_app/repositories/workout_repository.dart';

final workoutRepositoryProvider = Provider<WorkoutRepository>(
  (ref) => WorkoutRepository(
    ref.watch(databaseProvider),
    defaults: () => ref.read(exerciseSettingsProvider),
  ),
);

/// Resumen de todos los entrenamientos. Se actualiza solo cuando alguna
/// sesión cambia (ver [WorkoutNotifier]).
final workoutSummariesProvider = FutureProvider<List<WorkoutSummary>>(
  (ref) => ref.watch(workoutRepositoryProvider).getSummaries(),
);

/// Entrenamientos que se pueden retomar.
final incompleteWorkoutsProvider = FutureProvider<List<WorkoutSummary>>((
  ref,
) async {
  final all = await ref.watch(workoutSummariesProvider.future);
  return [
    for (final summary in all)
      if (!summary.isComplete) summary,
  ];
});

/// Estado de un entrenamiento abierto. Cada cambio se refleja al instante en
/// pantalla y se guarda enseguida; si falla, se recarga lo guardado.
class WorkoutNotifier extends AsyncNotifier<WorkoutDetail> {
  WorkoutNotifier(this.workoutId);

  final int workoutId;

  WorkoutRepository get _repository => ref.read(workoutRepositoryProvider);

  @override
  Future<WorkoutDetail> build() async {
    final detail = await _repository.getWorkout(workoutId);
    if (detail == null) {
      throw StateError('El entrenamiento $workoutId no existe.');
    }
    return detail;
  }

  /// Guarda los valores y el estado de una serie.
  Future<void> updateSet(WorkoutSet updated) {
    return _optimistic(
      change: (current) => current.withSet(updated),
      save: () => _repository.updateSet(updated),
    );
  }

  /// Cambia solo el estado de una serie (hecha, omitida o pendiente).
  Future<void> setSetStatus(int setId, SetStatus status) async {
    if (!state.hasValue) await future;
    final current = state.requireValue.findSet(setId);
    if (current == null) return;

    await updateSet(current.copyWith(status: status));
  }

  /// Cambia la posición de un ejercicio solo en esta sesión. [newIndex] es
  /// la posición final.
  Future<void> moveExercise(int oldIndex, int newIndex) async {
    if (!state.hasValue) await future;
    final current = state.requireValue;
    final moved = current.withExerciseMoved(oldIndex, newIndex);
    if (identical(moved, current)) return;

    final orderedIds = [for (final e in moved.exercises) e.id];
    await _optimistic(
      change: (_) => moved,
      save: () => _repository.reorderExercises(workoutId, orderedIds),
    );
  }

  Future<void> skipExercise(int workoutExerciseId) {
    return _persistThenReload(
      () => _repository.skipExercise(workoutExerciseId),
    );
  }

  Future<void> reopenExercise(int workoutExerciseId) {
    return _persistThenReload(
      () => _repository.reopenExercise(workoutExerciseId),
    );
  }

  Future<void> addSet(int workoutExerciseId) {
    return _persistThenReload(() async {
      await _repository.addSet(workoutExerciseId);
    });
  }

  Future<void> removeSet(int setId) {
    return _persistThenReload(() => _repository.removeSet(setId));
  }

  /// Agrega un ejercicio nuevo a esta sesión (no a la rutina). Devuelve su
  /// id para poder desplegarlo.
  Future<int> addExercise(String name) async {
    if (!state.hasValue) await future;
    final id = await _repository.addExercise(workoutId, name);
    await _reload();
    ref.invalidate(workoutSummariesProvider);
    return id;
  }

  /// Cambios que no necesitan reflejarse antes de guardar: se guardan y
  /// después se vuelve a leer el estado real.
  Future<void> _persistThenReload(Future<void> Function() save) async {
    if (!state.hasValue) await future;
    await save();
    await _reload();
    ref.invalidate(workoutSummariesProvider);
  }

  /// Muestra el cambio al instante y lo guarda después. Si guardar falla,
  /// vuelve a leer lo guardado y relanza el error.
  Future<void> _optimistic({
    required WorkoutDetail Function(WorkoutDetail current) change,
    required Future<void> Function() save,
  }) async {
    if (!state.hasValue) await future;
    state = AsyncData(change(state.requireValue));

    try {
      await save();
    } catch (_) {
      await _reload();
      rethrow;
    }
    ref.invalidate(workoutSummariesProvider);
  }

  Future<void> _reload() async {
    final detail = await _repository.getWorkout(workoutId);
    if (detail != null) state = AsyncData(detail);
  }
}

/// Un entrenamiento por su id.
final workoutProvider =
    AsyncNotifierProvider.family<WorkoutNotifier, WorkoutDetail, int>(
      WorkoutNotifier.new,
    );
