import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/chart_geometry.dart';

void main() {
  group('niceScale', () {
    test('redondea a marcas de a 10', () {
      final scale = niceScale(40, 62.5);

      expect(scale.ticks, [40, 50, 60, 70]);
      expect(scale.min, 40);
      expect(scale.max, 70);
    });

    test('usa pasos de 2.5 cuando conviene (discos de gimnasio)', () {
      expect(niceScale(0, 7).ticks, [0, 2.5, 5, 7.5]);
    });

    test('con valores iguales agrega margen alrededor', () {
      expect(niceScale(10, 10).ticks, [9, 10, 11]);
    });

    test('con todo en cero sigue siendo una escala válida', () {
      final scale = niceScale(0, 0);

      expect(scale.ticks, [0, 0.5, 1]);
    });

    test('valores no negativos nunca generan un eje negativo', () {
      final scale = niceScale(0.2, 0.2);

      expect(scale.min, 0);
      expect(scale.max, greaterThan(0.2));
    });
  });

  group('chartXPositions', () {
    test('reparte las fechas en proporción al tiempo', () {
      final xs = chartXPositions(
        [
          DateTime.utc(2026, 12, 1),
          DateTime.utc(2026, 12, 2),
          DateTime.utc(2026, 12, 4),
        ],
        left: 0,
        right: 300,
      );

      expect(xs[0], 0);
      expect(xs[1], closeTo(100, 1e-9));
      expect(xs[2], closeTo(300, 1e-9));
    });

    test('una sola fecha, o todas iguales, queda en el centro', () {
      final date = DateTime.utc(2026, 12, 1);

      expect(chartXPositions([date], left: 0, right: 200), [100]);
      expect(chartXPositions([date, date], left: 0, right: 200), [100, 100]);
    });

    test('sin fechas devuelve una lista vacía', () {
      expect(chartXPositions(const [], left: 0, right: 200), isEmpty);
    });
  });

  test('nearestIndex elige la posición más cercana', () {
    const xs = [0.0, 100.0, 300.0];

    expect(nearestIndex(xs, 40), 0);
    expect(nearestIndex(xs, 60), 1);
    expect(nearestIndex(xs, 250), 2);
    expect(nearestIndex(xs, -50), 0);
    expect(nearestIndex(xs, 1000), 2);
  });
}
