/// Cómo se mide cada serie de un ejercicio.
enum MeasurementType {
  reps('reps', 'Repeticiones'),
  duration('duration', 'Duración');

  const MeasurementType(this.dbValue, this.label);

  /// Valor guardado en SQLite. No debe cambiar nunca.
  final String dbValue;

  /// Texto que se muestra al usuario.
  final String label;

  static MeasurementType fromDb(String value) {
    return values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () =>
          throw FormatException('Valor inválido para MeasurementType: $value'),
    );
  }
}

/// A qué corresponde el peso indicado.
enum WeightMode {
  total('total', 'Peso total'),
  perHand('per_hand', 'Por mano / mancuerna'),
  perSide('per_side', 'Por lado');

  const WeightMode(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static WeightMode fromDb(String value) {
    return values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () =>
          throw FormatException('Valor inválido para WeightMode: $value'),
    );
  }
}

/// Si las repeticiones o la duración corresponden a cada lado, pierna o mano.
enum SideMode {
  none('none', 'Ambos lados'),
  eachSide('each_side', 'Cada lado'),
  eachLeg('each_leg', 'Cada pierna'),
  eachHand('each_hand', 'Cada mano');

  const SideMode(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static SideMode fromDb(String value) {
    return values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () =>
          throw FormatException('Valor inválido para SideMode: $value'),
    );
  }
}

/// Estado de una serie dentro de un entrenamiento.
enum SetStatus {
  pending('pending', 'Pendiente'),
  completed('completed', 'Realizada'),
  skipped('skipped', 'Omitida');

  const SetStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static SetStatus fromDb(String value) {
    return values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () =>
          throw FormatException('Valor inválido para SetStatus: $value'),
    );
  }
}
