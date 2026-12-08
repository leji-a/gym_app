import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout_exercise.dart';
import 'package:gym_app/models/workout_set.dart';

/// Un ejercicio de la sesión junto con sus series, ya ordenadas.
class WorkoutExerciseDetail {
  const WorkoutExerciseDetail({required this.exercise, required this.sets});

  final WorkoutExercise exercise;
  final List<WorkoutSet> sets;

  /// Identificador del ejercicio. Solo válido para ejercicios ya guardados.
  int get id => exercise.id!;

  int get pendingCount => _count(SetStatus.pending);
  int get completedCount => _count(SetStatus.completed);
  int get skippedCount => _count(SetStatus.skipped);

  /// Todas sus series fueron omitidas.
  bool get isSkipped => sets.isNotEmpty && skippedCount == sets.length;

  /// No quedan series pendientes y se realizó al menos una.
  bool get isDone => pendingCount == 0 && completedCount > 0;

  /// Primera serie pendiente de este ejercicio, o null si no hay.
  WorkoutSet? get nextPendingSet {
    for (final set in sets) {
      if (set.status == SetStatus.pending) return set;
    }
    return null;
  }

  int _count(SetStatus status) {
    return sets.where((set) => set.status == status).length;
  }

  WorkoutExerciseDetail copyWith({
    WorkoutExercise? exercise,
    List<WorkoutSet>? sets,
  }) {
    return WorkoutExerciseDetail(
      exercise: exercise ?? this.exercise,
      sets: sets ?? this.sets,
    );
  }
}
