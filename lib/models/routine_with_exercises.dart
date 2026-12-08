import 'package:gym_app/models/routine.dart';
import 'package:gym_app/models/routine_exercise.dart';

/// Una rutina junto con sus ejercicios, ya ordenados.
class RoutineWithExercises {
  const RoutineWithExercises({required this.routine, required this.exercises});

  final Routine routine;
  final List<RoutineExercise> exercises;

  /// Identificador de la rutina. Solo válido para rutinas ya guardadas.
  int get id => routine.id!;

  RoutineWithExercises copyWith({
    Routine? routine,
    List<RoutineExercise>? exercises,
  }) {
    return RoutineWithExercises(
      routine: routine ?? this.routine,
      exercises: exercises ?? this.exercises,
    );
  }
}
