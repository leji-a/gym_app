import 'package:gym_app/core/number_format.dart';
import 'package:gym_app/models/enums.dart';

/// Texto del resultado de una serie: "55 kg × 5 rep", "45 s",
/// "17.5 kg por mano × 8 rep". Devuelve "—" si no hay ningún valor.
String describeSetResult({
  required MeasurementType measurementType,
  double? weightKg,
  int? reps,
  int? durationSeconds,
  WeightMode weightMode = WeightMode.total,
}) {
  final parts = <String>[];

  if (weightKg != null) {
    final suffix = switch (weightMode) {
      WeightMode.total => '',
      WeightMode.perHand => ' por mano',
      WeightMode.perSide => ' por lado',
    };
    parts.add('${formatNumber(weightKg)} kg$suffix');
  }

  if (measurementType == MeasurementType.reps) {
    if (reps != null) parts.add('$reps rep');
  } else {
    if (durationSeconds != null) parts.add('$durationSeconds s');
  }

  return parts.isEmpty ? '—' : parts.join(' × ');
}
