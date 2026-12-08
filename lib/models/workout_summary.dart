import 'package:gym_app/core/workout_status.dart';
import 'package:gym_app/models/workout.dart';

/// Resumen liviano de un entrenamiento: la sesión y sus conteos de series.
/// Sirve para listas (Inicio, Historial) sin cargar todos los detalles.
class WorkoutSummary {
  const WorkoutSummary({
    required this.workout,
    required this.totalSets,
    required this.completedSets,
    required this.skippedSets,
  });

  /// Lee una fila de la consulta de resumen (columnas de `workouts` más
  /// `total_sets`, `completed_sets` y `skipped_sets`).
  factory WorkoutSummary.fromMap(Map<String, Object?> map) {
    return WorkoutSummary(
      workout: Workout.fromMap(map),
      totalSets: map['total_sets'] as int,
      completedSets: map['completed_sets'] as int,
      skippedSets: map['skipped_sets'] as int,
    );
  }

  final Workout workout;
  final int totalSets;
  final int completedSets;
  final int skippedSets;

  int get pendingSets => totalSets - completedSets - skippedSets;

  bool get isComplete {
    return isWorkoutComplete(
      pendingSets: pendingSets,
      completedSets: completedSets,
    );
  }
}
