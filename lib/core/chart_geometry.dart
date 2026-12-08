import 'dart:math' as math;

/// Márgenes del área de dibujo del gráfico (en píxeles lógicos).
const double chartLeftPadding = 52;
const double chartRightPadding = 16;
const double chartTopPadding = 12;
const double chartBottomPadding = 28;

/// Escala "linda" del eje vertical: límites y marcas en valores redondos.
class AxisScale {
  const AxisScale({required this.min, required this.max, required this.ticks});

  final double min;
  final double max;
  final List<double> ticks;
}

/// Calcula una escala con marcas redondas (1, 2, 2.5, 5, 10 por potencias de
/// diez) que contiene a [dataMin]..[dataMax]. Si todos los valores son
/// iguales, agrega margen para que la línea no quede pegada a un borde.
/// Los valores no negativos nunca producen un eje con números negativos.
AxisScale niceScale(double dataMin, double dataMax, {int maxTicks = 4}) {
  assert(maxTicks >= 2);

  var low = dataMin;
  var high = dataMax;
  if (high - low < 1e-9) {
    final padding = math.max(high.abs() * 0.1, 1.0);
    low -= padding;
    high += padding;
  }
  if (dataMin >= 0 && low < 0) {
    low = 0;
  }

  final step = _niceStep((high - low) / (maxTicks - 1));
  final niceLow = (low / step).floor() * step;
  final niceHigh = (high / step).ceil() * step;
  final count = ((niceHigh - niceLow) / step).round();

  final ticks = [for (var i = 0; i <= count; i++) _clean(niceLow + i * step)];
  return AxisScale(min: ticks.first, max: ticks.last, ticks: ticks);
}

double _niceStep(double raw) {
  final exponent = (math.log(raw) / math.ln10).floor();
  final base = math.pow(10, exponent).toDouble();
  final fraction = raw / base;
  final nice = fraction <= 1
      ? 1.0
      : fraction <= 2
      ? 2.0
      : fraction <= 2.5
      ? 2.5
      : fraction <= 5
      ? 5.0
      : 10.0;
  return nice * base;
}

/// Quita el ruido de coma flotante (0.30000000000000004 -> 0.3).
double _clean(double value) => double.parse(value.toStringAsFixed(6));

/// Posición horizontal de cada fecha, proporcional al tiempo transcurrido.
///
/// [dates] debe venir ordenada de menor a mayor. Con una sola fecha, o con
/// todas iguales, los puntos quedan en el centro.
List<double> chartXPositions(
  List<DateTime> dates, {
  required double left,
  required double right,
}) {
  if (dates.isEmpty) return const [];

  final center = (left + right) / 2;
  final first = dates.first.millisecondsSinceEpoch;
  final last = dates.last.millisecondsSinceEpoch;
  if (dates.length == 1 || first == last) {
    return [for (final _ in dates) center];
  }

  final span = (last - first).toDouble();
  return [
    for (final date in dates)
      left + (date.millisecondsSinceEpoch - first) / span * (right - left),
  ];
}

/// Índice de la posición de [xs] más cercana a [dx]. [xs] no puede ser vacía.
int nearestIndex(List<double> xs, double dx) {
  assert(xs.isNotEmpty);
  var best = 0;
  var bestDistance = (xs.first - dx).abs();
  for (var i = 1; i < xs.length; i++) {
    final distance = (xs[i] - dx).abs();
    if (distance < bestDistance) {
      best = i;
      bestDistance = distance;
    }
  }
  return best;
}
