import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/chart_geometry.dart';
import 'package:gym_app/models/exercise_progress.dart';
import 'package:gym_app/widgets/progress_line_chart.dart';
import 'package:material_ui/material_ui.dart';

List<ProgressPoint> samplePoints() {
  ProgressPoint point(int seq, DateTime date, double value) {
    return ProgressPoint(
      date: date,
      workoutId: seq,
      sequenceNumber: seq,
      value: value,
    );
  }

  return [
    point(1, DateTime.utc(2026, 12, 1), 50),
    point(2, DateTime.utc(2026, 12, 2), 55),
    point(3, DateTime.utc(2026, 12, 4), 60),
  ];
}

Future<void> pumpChart(
  WidgetTester tester,
  List<ProgressPoint> points,
  ValueChanged<int> onSelected,
) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 400,
            child: ProgressLineChart(
              points: points,
              selectedIndex: points.length - 1,
              onSelected: onSelected,
              semanticsLabel: 'Gráfico de prueba',
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  List<double> xs() => chartXPositions(
    [for (final p in samplePoints()) p.date],
    left: chartLeftPadding,
    right: 400 - chartRightPadding,
  );

  testWidgets('tocar cerca de un punto lo selecciona', (tester) async {
    final selected = <int>[];
    await pumpChart(tester, samplePoints(), selected.add);
    final topLeft = tester.getTopLeft(find.byType(ProgressLineChart));

    await tester.tapAt(topLeft + Offset(xs()[0], 100));
    await tester.tapAt(topLeft + Offset(xs()[2], 100));

    expect(selected, [0, 2]);
  });

  testWidgets('arrastrar el dedo cambia la selección', (tester) async {
    final selected = <int>[];
    await pumpChart(tester, samplePoints(), selected.add);
    final topLeft = tester.getTopLeft(find.byType(ProgressLineChart));

    await tester.dragFrom(
      topLeft + Offset(xs()[0], 100),
      Offset(xs()[2] - xs()[0], 0),
    );

    expect(selected, isNotEmpty);
    expect(selected.last, 2);
  });

  testWidgets('un solo punto se dibuja sin errores', (tester) async {
    await pumpChart(tester, [samplePoints().first], (_) {});

    expect(tester.takeException(), isNull);
    expect(find.byType(ProgressLineChart), findsOneWidget);
  });
}
