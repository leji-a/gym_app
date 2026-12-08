import 'package:gym_app/core/number_format.dart';
import 'package:gym_app/models/enums.dart';

/// Resume el objetivo de un ejercicio en una línea.
///
/// Ejemplos: "4 × 6 rep · 55 kg", "4 × 20 s · cada lado",
/// "4 × 8 rep · 17.5 kg por mano".
String describeExerciseTarget({
  required MeasurementType measurementType,
  required int sets,
  int? reps,
  int? durationSeconds,
  double? weightKg,
  WeightMode weightMode = WeightMode.total,
  SideMode sideMode = SideMode.none,
}) {
  final isReps = measurementType == MeasurementType.reps;
  final value = isReps ? reps : durationSeconds;
  final unit = isReps ? 'rep' : 's';

  final parts = <String>[
    value == null ? '$sets series' : '$sets × $value $unit',
  ];

  if (weightKg != null) {
    final suffix = switch (weightMode) {
      WeightMode.total => '',
      WeightMode.perHand => ' por mano',
      WeightMode.perSide => ' por lado',
    };
    parts.add('${formatNumber(weightKg)} kg$suffix');
  }

  if (sideMode != SideMode.none) {
    parts.add(sideMode.label.toLowerCase());
  }

  return parts.join(' · ');
}
