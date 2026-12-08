import 'package:gym_app/models/enums.dart';

/// Qué se grafica de un ejercicio en cada sesión.
enum ProgressMetric {
  maxWeight(
    label: 'Peso máximo',
    unit: 'kg',
    description: 'El peso más alto que usaste en una serie de cada sesión.',
  ),
  volume(
    label: 'Volumen',
    unit: 'kg',
    description:
        'Suma de peso × repeticiones de todas las series de la sesión.',
  ),
  totalReps(
    label: 'Repeticiones totales',
    unit: 'rep',
    description: 'Repeticiones sumadas de todas las series de la sesión.',
  ),
  bestReps(
    label: 'Mejor serie',
    unit: 'rep',
    description: 'Las repeticiones de tu mejor serie en cada sesión.',
  ),
  totalDuration(
    label: 'Tiempo total',
    unit: 's',
    description: 'Segundos sumados de todas las series de la sesión.',
  ),
  longestDuration(
    label: 'Serie más larga',
    unit: 's',
    description: 'La duración de tu serie más larga en cada sesión.',
  );

  const ProgressMetric({
    required this.label,
    required this.unit,
    required this.description,
  });

  final String label;
  final String unit;
  final String description;
}

/// Una serie realizada, reducida a lo que importa para el progreso.
class LoggedSet {
  const LoggedSet({this.weightKg, this.reps, this.durationSeconds});

  final double? weightKg;
  final int? reps;
  final int? durationSeconds;
}

/// Un ejercicio tal como se hizo en un entrenamiento, con sus series
/// realizadas (las pendientes y omitidas no se incluyen).
class ExerciseEntry {
  const ExerciseEntry({
    required this.workoutId,
    required this.sequenceNumber,
    required this.date,
    required this.name,
    required this.measurementType,
    required this.weightMode,
    required this.sets,
  });

  final int workoutId;
  final int sequenceNumber;
  final DateTime date;
  final String name;
  final MeasurementType measurementType;
  final WeightMode weightMode;
  final List<LoggedSet> sets;
}

/// Forma de medir un ejercicio: lo que no se puede mezclar en un mismo
/// gráfico (repeticiones vs duración, peso total vs por mano vs por lado).
class ProgressVariant {
  const ProgressVariant(this.measurementType, this.weightMode);

  final MeasurementType measurementType;
  final WeightMode weightMode;

  String get label {
    final measure = switch (measurementType) {
      MeasurementType.reps => 'Repeticiones',
      MeasurementType.duration => 'Duración',
    };
    final weight = switch (weightMode) {
      WeightMode.total => 'peso total',
      WeightMode.perHand => 'peso por mano',
      WeightMode.perSide => 'peso por lado',
    };
    return '$measure · $weight';
  }

  @override
  bool operator ==(Object other) {
    return other is ProgressVariant &&
        other.measurementType == measurementType &&
        other.weightMode == weightMode;
  }

  @override
  int get hashCode => Object.hash(measurementType, weightMode);
}

/// Un ejercicio en una sesión (con todas sus series realizadas juntas).
class ExerciseSession {
  const ExerciseSession({
    required this.workoutId,
    required this.sequenceNumber,
    required this.date,
    required this.sets,
  });

  final int workoutId;
  final int sequenceNumber;
  final DateTime date;
  final List<LoggedSet> sets;
}

/// Todas las sesiones de un ejercicio con una misma forma de medirlo,
/// de la más antigua a la más reciente.
class VariantHistory {
  const VariantHistory({required this.variant, required this.sessions});

  final ProgressVariant variant;
  final List<ExerciseSession> sessions;

  DateTime get lastDate => sessions.last.date;
}

/// Historial de un ejercicio (agrupado por nombre normalizado).
class ExerciseHistory {
  const ExerciseHistory({
    required this.key,
    required this.name,
    required this.variants,
  });

  /// Clave normalizada del nombre (ver `normalizeExerciseName`).
  final String key;

  /// Nombre tal como se escribió en la sesión más reciente.
  final String name;

  /// Formas de medirlo, la más usada primero.
  final List<VariantHistory> variants;

  int get sessionCount {
    return variants.fold(0, (total, v) => total + v.sessions.length);
  }

  DateTime get lastDate {
    return variants
        .map((v) => v.lastDate)
        .reduce((a, b) => a.isAfter(b) ? a : b);
  }
}

/// Un punto del gráfico: el valor de una métrica en una sesión.
class ProgressPoint {
  const ProgressPoint({
    required this.date,
    required this.workoutId,
    required this.sequenceNumber,
    required this.value,
  });

  final DateTime date;
  final int workoutId;
  final int sequenceNumber;
  final double value;
}
