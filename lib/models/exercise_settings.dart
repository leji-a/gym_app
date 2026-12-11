import 'package:gym_app/core/app_constants.dart' as constants;

/// Opciones que se ofrecen para cada incremento de los botones + y −.
const List<double> weightStepOptions = [0.5, 1, 1.25, 2.5, 5, 10];
const List<double> repsStepOptions = [1, 2, 5];
const List<double> durationStepOptions = [1, 5, 10, 15, 30];
const List<double> setsStepOptions = [1, 2];

/// Preferencias para cargar ejercicios: cuánto suman los botones + y −, y
/// con qué valores arranca un ejercicio nuevo.
///
/// Los valores de fábrica son las constantes de `app_constants.dart`.
class ExerciseSettings {
  const ExerciseSettings({
    this.weightStepKg = constants.weightStepKg,
    this.repsStep = constants.repsStep,
    this.durationStepSeconds = constants.durationStepSeconds,
    this.setsStep = constants.setsStep,
    this.defaultSets = constants.defaultTargetSets,
    this.defaultReps = constants.defaultTargetReps,
    this.defaultDurationSeconds = constants.defaultTargetDurationSeconds,
  });

  /// Reconstruye las preferencias desde lo guardado. Si falta un valor o no
  /// es válido, usa el de fábrica en lugar de fallar.
  factory ExerciseSettings.fromStored({
    double? weightStepKg,
    double? repsStep,
    double? durationStepSeconds,
    double? setsStep,
    int? defaultSets,
    int? defaultReps,
    int? defaultDurationSeconds,
  }) {
    const d = ExerciseSettings();

    double step(double? value, List<double> options, double fallback) {
      return value != null && options.contains(value) ? value : fallback;
    }

    int count(int? value, int max, int fallback) {
      return value != null && value >= 1 && value <= max ? value : fallback;
    }

    return ExerciseSettings(
      weightStepKg: step(weightStepKg, weightStepOptions, d.weightStepKg),
      repsStep: step(repsStep, repsStepOptions, d.repsStep),
      durationStepSeconds: step(
        durationStepSeconds,
        durationStepOptions,
        d.durationStepSeconds,
      ),
      setsStep: step(setsStep, setsStepOptions, d.setsStep),
      defaultSets: count(defaultSets, maxSets, d.defaultSets),
      defaultReps: count(defaultReps, maxReps, d.defaultReps),
      defaultDurationSeconds: count(
        defaultDurationSeconds,
        maxDurationSeconds,
        d.defaultDurationSeconds,
      ),
    );
  }

  static const int maxSets = 99;
  static const int maxReps = 999;
  static const int maxDurationSeconds = 3600;

  /// Incrementos de los botones + y −.
  final double weightStepKg;
  final double repsStep;
  final double durationStepSeconds;
  final double setsStep;

  /// Valores iniciales de un ejercicio nuevo.
  final int defaultSets;
  final int defaultReps;
  final int defaultDurationSeconds;

  /// Copia con los cambios indicados. Los valores iniciales se mantienen
  /// dentro de sus límites.
  ExerciseSettings copyWith({
    double? weightStepKg,
    double? repsStep,
    double? durationStepSeconds,
    double? setsStep,
    int? defaultSets,
    int? defaultReps,
    int? defaultDurationSeconds,
  }) {
    int clamp(int value, int max) =>
        value < 1 ? 1 : (value > max ? max : value);

    return ExerciseSettings(
      weightStepKg: weightStepKg ?? this.weightStepKg,
      repsStep: repsStep ?? this.repsStep,
      durationStepSeconds: durationStepSeconds ?? this.durationStepSeconds,
      setsStep: setsStep ?? this.setsStep,
      defaultSets: clamp(defaultSets ?? this.defaultSets, maxSets),
      defaultReps: clamp(defaultReps ?? this.defaultReps, maxReps),
      defaultDurationSeconds: clamp(
        defaultDurationSeconds ?? this.defaultDurationSeconds,
        maxDurationSeconds,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ExerciseSettings &&
        other.weightStepKg == weightStepKg &&
        other.repsStep == repsStep &&
        other.durationStepSeconds == durationStepSeconds &&
        other.setsStep == setsStep &&
        other.defaultSets == defaultSets &&
        other.defaultReps == defaultReps &&
        other.defaultDurationSeconds == defaultDurationSeconds;
  }

  @override
  int get hashCode => Object.hash(
    weightStepKg,
    repsStep,
    durationStepSeconds,
    setsStep,
    defaultSets,
    defaultReps,
    defaultDurationSeconds,
  );
}
