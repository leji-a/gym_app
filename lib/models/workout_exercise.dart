import 'package:gym_app/core/exercise_name.dart';
import 'package:gym_app/models/enums.dart';

/// Ejercicio dentro de una sesión: una copia de la configuración que tenía
/// el ejercicio de la rutina al iniciar el entrenamiento.
class WorkoutExercise {
  const WorkoutExercise({
    this.id,
    required this.workoutId,
    this.routineExerciseId,
    required this.nameSnapshot,
    required this.position,
    required this.measurementType,
    required this.targetSets,
    this.targetReps,
    this.targetDurationSeconds,
    this.targetWeightKg,
    this.weightMode = WeightMode.total,
    this.sideMode = SideMode.none,
    this.notesSnapshot,
  });

  static const String table = 'workout_exercises';

  final int? id;
  final int workoutId;

  /// Ejercicio de origen. Pasa a null si se elimina de la rutina.
  final int? routineExerciseId;
  final String nameSnapshot;

  /// Posición dentro de esta sesión (puede diferir de la de la rutina).
  final int position;
  final MeasurementType measurementType;
  final int targetSets;
  final int? targetReps;
  final int? targetDurationSeconds;
  final double? targetWeightKg;
  final WeightMode weightMode;
  final SideMode sideMode;
  final String? notesSnapshot;

  /// Nombre normalizado, usado para agrupar registros en Progreso.
  String get nameNormalized => normalizeExerciseName(nameSnapshot);

  factory WorkoutExercise.fromMap(Map<String, Object?> map) {
    return WorkoutExercise(
      id: map['id'] as int?,
      workoutId: map['workout_id'] as int,
      routineExerciseId: map['routine_exercise_id'] as int?,
      nameSnapshot: map['name_snapshot'] as String,
      position: map['position'] as int,
      measurementType: MeasurementType.fromDb(
        map['measurement_type_snapshot'] as String,
      ),
      targetSets: map['target_sets'] as int,
      targetReps: map['target_reps'] as int?,
      targetDurationSeconds: map['target_duration_seconds'] as int?,
      targetWeightKg: (map['target_weight_kg'] as num?)?.toDouble(),
      weightMode: WeightMode.fromDb(map['weight_mode'] as String),
      sideMode: SideMode.fromDb(map['side_mode'] as String),
      notesSnapshot: map['notes_snapshot'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'workout_id': workoutId,
      'routine_exercise_id': routineExerciseId,
      'name_snapshot': nameSnapshot,
      'name_normalized': nameNormalized,
      'position': position,
      'measurement_type_snapshot': measurementType.dbValue,
      'target_sets': targetSets,
      'target_reps': targetReps,
      'target_duration_seconds': targetDurationSeconds,
      'target_weight_kg': targetWeightKg,
      'weight_mode': weightMode.dbValue,
      'side_mode': sideMode.dbValue,
      'notes_snapshot': notesSnapshot,
    };
  }

  /// Copia el ejercicio con otra posición dentro de la sesión.
  WorkoutExercise withPosition(int position) {
    return WorkoutExercise(
      id: id,
      workoutId: workoutId,
      routineExerciseId: routineExerciseId,
      nameSnapshot: nameSnapshot,
      position: position,
      measurementType: measurementType,
      targetSets: targetSets,
      targetReps: targetReps,
      targetDurationSeconds: targetDurationSeconds,
      targetWeightKg: targetWeightKg,
      weightMode: weightMode,
      sideMode: sideMode,
      notesSnapshot: notesSnapshot,
    );
  }
}
