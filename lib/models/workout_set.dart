import 'package:gym_app/models/enums.dart';

/// Serie individual de un ejercicio dentro de una sesión.
class WorkoutSet {
  const WorkoutSet({
    this.id,
    required this.workoutExerciseId,
    required this.setNumber,
    this.status = SetStatus.pending,
    this.actualWeightKg,
    this.actualReps,
    this.actualDurationSeconds,
  });

  static const String table = 'workout_sets';

  final int? id;
  final int workoutExerciseId;

  /// Número de serie dentro del ejercicio, empezando en 1.
  final int setNumber;
  final SetStatus status;
  final double? actualWeightKg;
  final int? actualReps;
  final int? actualDurationSeconds;

  factory WorkoutSet.fromMap(Map<String, Object?> map) {
    return WorkoutSet(
      id: map['id'] as int?,
      workoutExerciseId: map['workout_exercise_id'] as int,
      setNumber: map['set_number'] as int,
      status: SetStatus.fromDb(map['status'] as String),
      actualWeightKg: (map['actual_weight_kg'] as num?)?.toDouble(),
      actualReps: map['actual_reps'] as int?,
      actualDurationSeconds: map['actual_duration_seconds'] as int?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'workout_exercise_id': workoutExerciseId,
      'set_number': setNumber,
      'status': status.dbValue,
      'actual_weight_kg': actualWeightKg,
      'actual_reps': actualReps,
      'actual_duration_seconds': actualDurationSeconds,
    };
  }

  /// Copia la serie cambiando solo los campos indicados.
  ///
  /// Los valores opcionales (peso, repeticiones, duración) reciben una
  /// función para distinguir "no cambiar" (se omite el parámetro) de "dejar
  /// vacío" (`actualWeightKg: () => null`).
  WorkoutSet copyWith({
    int? id,
    int? workoutExerciseId,
    int? setNumber,
    SetStatus? status,
    double? Function()? actualWeightKg,
    int? Function()? actualReps,
    int? Function()? actualDurationSeconds,
  }) {
    return WorkoutSet(
      id: id ?? this.id,
      workoutExerciseId: workoutExerciseId ?? this.workoutExerciseId,
      setNumber: setNumber ?? this.setNumber,
      status: status ?? this.status,
      actualWeightKg: actualWeightKg != null
          ? actualWeightKg()
          : this.actualWeightKg,
      actualReps: actualReps != null ? actualReps() : this.actualReps,
      actualDurationSeconds: actualDurationSeconds != null
          ? actualDurationSeconds()
          : this.actualDurationSeconds,
    );
  }
}
