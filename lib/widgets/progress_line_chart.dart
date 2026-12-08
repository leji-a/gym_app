import 'dart:math' as math;

import 'package:gym_app/core/calendar_grid.dart';
import 'package:gym_app/core/chart_geometry.dart';
import 'package:gym_app/core/date_format.dart';
import 'package:gym_app/core/number_format.dart';
import 'package:gym_app/models/exercise_progress.dart';
import 'package:material_ui/material_ui.dart';

/// Gráfico de línea del progreso de un ejercicio.
///
/// Tocar o arrastrar el dedo selecciona el punto más cercano
/// ([onSelected]); [selectedIndex] es el punto resaltado.
class ProgressLineChart extends StatelessWidget {
  const ProgressLineChart({
    super.key,
    required this.points,
    required this.selectedIndex,
    required this.onSelected,
    required this.semanticsLabel,
    this.height = 220,
  });

  /// Puntos ordenados de la sesión más antigua a la más reciente.
  final List<ProgressPoint> points;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final String semanticsLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return SizedBox(height: height);

    final scheme = Theme.of(context).colorScheme;
    final values = [for (final point in points) point.value];
    final scale = niceScale(values.reduce(math.min), values.reduce(math.max));

    return Semantics(
      label: semanticsLabel,
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final xs = chartXPositions(
              [for (final point in points) point.date],
              left: chartLeftPadding,
              right: width - chartRightPadding,
            );

            void select(Offset position) {
              onSelected(nearestIndex(xs, position.dx));
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => select(details.localPosition),
              onHorizontalDragUpdate: (details) =>
                  select(details.localPosition),
              child: CustomPaint(
                size: Size(width, height),
                painter: ProgressChartPainter(
                  points: points,
                  scale: scale,
                  selectedIndex: selectedIndex,
                  lineColor: scheme.primary,
                  gridColor: scheme.outlineVariant,
                  labelColor: scheme.onSurfaceVariant,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class ProgressChartPainter extends CustomPainter {
  ProgressChartPainter({
    required this.points,
    required this.scale,
    required this.selectedIndex,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<ProgressPoint> points;
  final AxisScale scale;
  final int selectedIndex;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;

  double _y(double value, Rect plot) {
    final fraction = (value - scale.min) / (scale.max - scale.min);
    return plot.bottom - fraction * plot.height;
  }

  void _text(
    Canvas canvas,
    String text,
    Offset anchor, {
    TextAlign align = TextAlign.left,
    bool middle = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: labelColor, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    var dx = anchor.dx;
    if (align == TextAlign.right) {
      dx -= painter.width;
    } else if (align == TextAlign.center) {
      dx -= painter.width / 2;
    }
    final dy = middle ? anchor.dy - painter.height / 2 : anchor.dy;
    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(
      chartLeftPadding,
      chartTopPadding,
      size.width - chartRightPadding,
      size.height - chartBottomPadding,
    );

    // Cuadrícula horizontal suave y números del eje vertical.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final tick in scale.ticks) {
      final y = _y(tick, plot);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _text(
        canvas,
        formatNumber(tick),
        Offset(plot.left - 8, y),
        align: TextAlign.right,
        middle: true,
      );
    }

    final xs = chartXPositions(
      [for (final point in points) point.date],
      left: plot.left,
      right: plot.right,
    );
    final ys = [for (final point in points) _y(point.value, plot)];

    // Línea.
    if (points.length > 1) {
      final path = Path()..moveTo(xs.first, ys.first);
      for (var i = 1; i < xs.length; i++) {
        path.lineTo(xs[i], ys[i]);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }

    // Puntos (con muchas sesiones se achican para no amontonarse).
    final radius = points.length > 40 ? 2.5 : 4.0;
    final dotPaint = Paint()..color = lineColor;
    for (var i = 0; i < xs.length; i++) {
      canvas.drawCircle(Offset(xs[i], ys[i]), radius, dotPaint);
    }

    // Punto seleccionado: guía vertical, halo y punto más grande.
    if (selectedIndex >= 0 && selectedIndex < xs.length) {
      final x = xs[selectedIndex];
      final y = ys[selectedIndex];
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        Paint()
          ..color = labelColor.withValues(alpha: 0.35)
          ..strokeWidth = 1,
      );
      canvas.drawCircle(
        Offset(x, y),
        10,
        Paint()..color = lineColor.withValues(alpha: 0.2),
      );
      canvas.drawCircle(Offset(x, y), 5, dotPaint);
    }

    // Fechas del eje horizontal: la primera y la última.
    final labelY = plot.bottom + 8;
    final first = points.first.date;
    final last = points.last.date;
    if (points.length == 1 || isSameDay(first, last)) {
      _text(
        canvas,
        formatShortDate(first),
        Offset(xs.first, labelY),
        align: TextAlign.center,
      );
    } else {
      _text(canvas, formatShortDate(first), Offset(plot.left, labelY));
      _text(
        canvas,
        formatShortDate(last),
        Offset(plot.right, labelY),
        align: TextAlign.right,
      );
    }
  }

  @override
  bool shouldRepaint(ProgressChartPainter old) {
    return old.points != points ||
        old.selectedIndex != selectedIndex ||
        old.lineColor != lineColor ||
        old.gridColor != gridColor ||
        old.labelColor != labelColor;
  }
}
