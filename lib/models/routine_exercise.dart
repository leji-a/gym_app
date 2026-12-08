import 'package:gym_app/models/enums.dart';

/// Ejercicio dentro de una rutina.
class RoutineExercise {
  const RoutineExercise({
    this.id,
    required this.routineId,
    required this.name,
    required this.position,
    required this.measurementType,
    required this.targetSets,
    this.targetReps,
    this.targetDurationSeconds,
    this.targetWeightKg,
    this.weightMode = WeightMode.total,
    this.sideMode = SideMode.none,
    this.notes,
  });

  static const String table = 'routine_exercises';

  final int? id;
  final int routineId;
  final String name;
  final int position;
  final MeasurementType measurementType;
  final int targetSets;

  /// Repeticiones objetivo (ejercicios por repeticiones).
  final int? targetReps;

  /// Duración objetivo en segundos (ejercicios por tiempo).
  final int? targetDurationSeconds;

  /// Peso sugerido en kg. Es null en ejercicios de peso corporal.
  final double? targetWeightKg;
  final WeightMode weightMode;
  final SideMode sideMode;
  final String? notes;

  factory RoutineExercise.fromMap(Map<String, Object?> map) {
    return RoutineExercise(
      id: map['id'] as int?,
      routineId: map['routine_id'] as int,
      name: map['name'] as String,
      position: map['position'] as int,
      measurementType: MeasurementType.fromDb(
        map['measurement_type'] as String,
      ),
      targetSets: map['target_sets'] as int,
      targetReps: map['target_reps'] as int?,
      targetDurationSeconds: map['target_duration_seconds'] as int?,
      targetWeightKg: (map['target_weight_kg'] as num?)?.toDouble(),
      weightMode: WeightMode.fromDb(map['weight_mode'] as String),
      sideMode: SideMode.fromDb(map['side_mode'] as String),
      notes: map['notes'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'routine_id': routineId,
      'name': name,
      'position': position,
      'measurement_type': measurementType.dbValue,
      'target_sets': targetSets,
      'target_reps': targetReps,
      'target_duration_seconds': targetDurationSeconds,
      'target_weight_kg': targetWeightKg,
      'weight_mode': weightMode.dbValue,
      'side_mode': sideMode.dbValue,
      'notes': notes,
    };
  }

  /// Copia el ejercicio cambiando solo los campos indicados.
  ///
  /// Los campos opcionales (reps, duración, peso, notas) reciben una función
  /// para poder distinguir "no cambiar" (se omite el parámetro) de "dejar
  /// vacío" (`targetWeightKg: () => null`).
  RoutineExercise copyWith({
    int? id,
    int? routineId,
    String? name,
    int? position,
    MeasurementType? measurementType,
    int? targetSets,
    int? Function()? targetReps,
    int? Function()? targetDurationSeconds,
    double? Function()? targetWeightKg,
    WeightMode? weightMode,
    SideMode? sideMode,
    String? Function()? notes,
  }) {
    return RoutineExercise(
      id: id ?? this.id,
      routineId: routineId ?? this.routineId,
      name: name ?? this.name,
      position: position ?? this.position,
      measurementType: measurementType ?? this.measurementType,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps != null ? targetReps() : this.targetReps,
      targetDurationSeconds: targetDurationSeconds != null
          ? targetDurationSeconds()
          : this.targetDurationSeconds,
      targetWeightKg: targetWeightKg != null
          ? targetWeightKg()
          : this.targetWeightKg,
      weightMode: weightMode ?? this.weightMode,
      sideMode: sideMode ?? this.sideMode,
      notes: notes != null ? notes() : this.notes,
    );
  }
}
