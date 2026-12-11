import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/models/routine_exercise.dart';
import 'package:gym_app/models/routine_with_exercises.dart';
import 'package:gym_app/providers/database_provider.dart';
import 'package:gym_app/providers/exercise_settings_provider.dart';
import 'package:gym_app/repositories/routine_repository.dart';

final routineRepositoryProvider = Provider<RoutineRepository>(
  (ref) => RoutineRepository(
    ref.watch(databaseProvider),
    defaults: () => ref.read(exerciseSettingsProvider),
  ),
);

/// Lista de rutinas con sus ejercicios.
final routinesProvider =
    AsyncNotifierProvider<RoutinesNotifier, List<RoutineWithExercises>>(
      RoutinesNotifier.new,
    );

/// Estado de las rutinas y operaciones para modificarlas.
///
/// Los cambios se aplican primero en pantalla y se guardan enseguida en la
/// base (actualización optimista). Si el guardado falla, se recarga todo desde
/// la base y el error se vuelve a lanzar para poder avisar al usuario.
class RoutinesNotifier extends AsyncNotifier<List<RoutineWithExercises>> {
  RoutineRepository get _repository => ref.read(routineRepositoryProvider);

  @override
  Future<List<RoutineWithExercises>> build() {
    return ref.watch(routineRepositoryProvider).getAll();
  }

  /// Crea una rutina y devuelve su identificador.
  Future<int> createRoutine(String name) async {
    final created = await _repository.createRoutine(name);
    await _ensureLoaded();
    state = AsyncData([...state.requireValue, created]);
    return created.id;
  }

  Future<void> renameRoutine(int routineId, String name) {
    return _optimistic(
      change: (routines) => _mapRoutine(
        routines,
        routineId,
        (item) =>
            item.copyWith(routine: item.routine.copyWith(name: name.trim())),
      ),
      save: () => _repository.renameRoutine(routineId, name),
    );
  }

  Future<void> deleteRoutine(int routineId) {
    return _optimistic(
      change: (routines) => [
        for (final item in routines)
          if (item.id != routineId) item,
      ],
      save: () => _repository.deleteRoutine(routineId),
    );
  }

  /// Agrega un ejercicio al final de la rutina y lo devuelve.
  Future<RoutineExercise> addExercise(int routineId, String name) async {
    final created = await _repository.addExercise(routineId, name);
    await _ensureLoaded();
    state = AsyncData(
      _mapRoutine(
        state.requireValue,
        routineId,
        (item) => item.copyWith(exercises: [...item.exercises, created]),
      ),
    );
    return created;
  }

  Future<void> updateExercise(RoutineExercise exercise) {
    final clean = exercise.copyWith(name: exercise.name.trim());

    return _optimistic(
      change: (routines) => _mapRoutine(
        routines,
        clean.routineId,
        (item) => item.copyWith(
          exercises: [
            for (final e in item.exercises) e.id == clean.id ? clean : e,
          ],
        ),
      ),
      save: () => _repository.updateExercise(clean),
    );
  }

  Future<void> deleteExercise(int routineId, int exerciseId) {
    return _optimistic(
      change: (routines) => _mapRoutine(
        routines,
        routineId,
        (item) => item.copyWith(
          exercises: _withSequentialPositions([
            for (final e in item.exercises)
              if (e.id != exerciseId) e,
          ]),
        ),
      ),
      save: () => _repository.deleteExercise(exerciseId),
    );
  }

  /// Mueve un ejercicio de la posición [from] a la posición [to], donde [to]
  /// es el índice que tendrá en la lista resultante.
  Future<void> moveExercise(int routineId, int from, int to) {
    if (from == to) return Future<void>.value();

    late List<int> orderedIds;

    return _optimistic(
      change: (routines) => _mapRoutine(routines, routineId, (item) {
        final exercises = [...item.exercises];
        final moved = exercises.removeAt(from);
        exercises.insert(to, moved);

        final reordered = _withSequentialPositions(exercises);
        orderedIds = [for (final e in reordered) e.id!];
        return item.copyWith(exercises: reordered);
      }),
      save: () => _repository.reorderExercises(routineId, orderedIds),
    );
  }

  // --- Auxiliares ---

  Future<void> _ensureLoaded() async {
    if (!state.hasValue) await future;
  }

  Future<void> _optimistic({
    required List<RoutineWithExercises> Function(
      List<RoutineWithExercises> current,
    )
    change,
    required Future<void> Function() save,
  }) async {
    // Solo se espera si todavía no hay datos. Con datos cargados se sigue de
    // largo, sin ceder el turno, para que el estado cambie al instante.
    if (!state.hasValue) await future;

    // Estas dos líneas se ejecutan sin pausas: el estado cambia al instante.
    state = AsyncData(change(state.requireValue));

    try {
      await save();
    } catch (_) {
      state = AsyncData(await _repository.getAll());
      rethrow;
    }
  }

  List<RoutineWithExercises> _mapRoutine(
    List<RoutineWithExercises> routines,
    int routineId,
    RoutineWithExercises Function(RoutineWithExercises item) transform,
  ) {
    return [
      for (final item in routines)
        item.id == routineId ? transform(item) : item,
    ];
  }

  List<RoutineExercise> _withSequentialPositions(
    List<RoutineExercise> exercises,
  ) {
    return [
      for (var i = 0; i < exercises.length; i++)
        exercises[i].copyWith(position: i),
    ];
  }
}
