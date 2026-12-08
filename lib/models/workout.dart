/// Sesión de entrenamiento iniciada a partir de una rutina.
///
/// No tiene botón de finalización: si está completa o incompleta se deduce
/// de sus series.
class Workout {
  const Workout({
    this.id,
    this.routineId,
    required this.routineNameSnapshot,
    required this.sequenceNumber,
    required this.startedAt,
    required this.lastModifiedAt,
  });

  static const String table = 'workouts';

  final int? id;

  /// Rutina de origen. Pasa a null si la rutina se elimina.
  final int? routineId;

  /// Nombre de la rutina al momento de iniciar la sesión.
  final String routineNameSnapshot;

  /// Número secuencial del entrenamiento, independiente de las fechas.
  final int sequenceNumber;
  final DateTime startedAt;
  final DateTime lastModifiedAt;

  factory Workout.fromMap(Map<String, Object?> map) {
    return Workout(
      id: map['id'] as int?,
      routineId: map['routine_id'] as int?,
      routineNameSnapshot: map['routine_name_snapshot'] as String,
      sequenceNumber: map['sequence_number'] as int,
      startedAt: DateTime.fromMillisecondsSinceEpoch(map['started_at'] as int),
      lastModifiedAt: DateTime.fromMillisecondsSinceEpoch(
        map['last_modified_at'] as int,
      ),
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'routine_id': routineId,
      'routine_name_snapshot': routineNameSnapshot,
      'sequence_number': sequenceNumber,
      'started_at': startedAt.millisecondsSinceEpoch,
      'last_modified_at': lastModifiedAt.millisecondsSinceEpoch,
    };
  }
}
