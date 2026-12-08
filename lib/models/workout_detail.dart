import 'package:gym_app/core/workout_status.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout.dart';
import 'package:gym_app/models/workout_exercise_detail.dart';
import 'package:gym_app/models/workout_set.dart';

/// Una serie pendiente junto con el ejercicio al que pertenece.
typedef PendingSet = ({WorkoutExerciseDetail exercise, WorkoutSet set});

/// Un entrenamiento completo: la sesión, sus ejercicios y sus series.
class WorkoutDetail {
  const WorkoutDetail({required this.workout, required this.exercises});

  final Workout workout;

  /// Ejercicios en el orden actual de la sesión.
  final List<WorkoutExerciseDetail> exercises;

  /// Identificador del entrenamiento. Solo válido para sesiones guardadas.
  int get id => workout.id!;

  int get totalSets => exercises.fold(0, (sum, e) => sum + e.sets.length);
  int get completedSets =>
      exercises.fold(0, (sum, e) => sum + e.completedCount);
  int get skippedSets => exercises.fold(0, (sum, e) => sum + e.skippedCount);
  int get pendingSets => exercises.fold(0, (sum, e) => sum + e.pendingCount);

  bool get isComplete {
    return isWorkoutComplete(
      pendingSets: pendingSets,
      completedSets: completedSets,
    );
  }

  /// Primera serie pendiente de toda la sesión, en el orden actual.
  PendingSet? get nextPending {
    for (final exercise in exercises) {
      final set = exercise.nextPendingSet;
      if (set != null) return (exercise: exercise, set: set);
    }
    return null;
  }

  /// Próxima serie pendiente a partir de [setId], avanzando en el orden de
  /// la sesión. Si hacia adelante no queda ninguna, vuelve a mirar desde el
  /// principio (por ejemplo, ejercicios que se saltearon antes).
  PendingSet? nextPendingAfter(int setId) {
    final all = <PendingSet>[
      for (final exercise in exercises)
        for (final set in exercise.sets) (exercise: exercise, set: set),
    ];
    final index = all.indexWhere((item) => item.set.id == setId);
    final ordered = [...all.skip(index + 1), ...all.take(index + 1)];

    for (final item in ordered) {
      if (item.set.status == SetStatus.pending) return item;
    }
    return null;
  }

  WorkoutSet? findSet(int setId) {
    for (final exercise in exercises) {
      for (final set in exercise.sets) {
        if (set.id == setId) return set;
      }
    }
    return null;
  }

  /// Devuelve una copia con [updated] en lugar de la serie con ese id.
  WorkoutDetail withSet(WorkoutSet updated) {
    return copyWith(
      exercises: [
        for (final exercise in exercises)
          if (exercise.id == updated.workoutExerciseId)
            exercise.copyWith(
              sets: [
                for (final set in exercise.sets)
                  if (set.id == updated.id) updated else set,
              ],
            )
          else
            exercise,
      ],
    );
  }

  /// Mueve un ejercicio. [newIndex] es la posición final (la que entrega
  /// `onReorderItem`). Si el movimiento no cambia nada, devuelve `this`.
  WorkoutDetail withExerciseMoved(int oldIndex, int newIndex) {
    final last = exercises.length - 1;
    final invalid =
        oldIndex == newIndex ||
        oldIndex < 0 ||
        oldIndex > last ||
        newIndex < 0 ||
        newIndex > last;
    if (invalid) return this;

    final list = [...exercises];
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);

    return copyWith(
      exercises: [
        for (var i = 0; i < list.length; i++)
          list[i].copyWith(exercise: list[i].exercise.withPosition(i)),
      ],
    );
  }

  WorkoutDetail copyWith({
    Workout? workout,
    List<WorkoutExerciseDetail>? exercises,
  }) {
    return WorkoutDetail(
      workout: workout ?? this.workout,
      exercises: exercises ?? this.exercises,
    );
  }
}
