import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/workout_calendar.dart';
import 'package:gym_app/models/workout.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:gym_app/widgets/history_calendar.dart';
import 'package:material_ui/material_ui.dart';

WorkoutSummary session(int id, DateTime startedAt, {required bool complete}) {
  return WorkoutSummary(
    workout: Workout(
      id: id,
      routineNameSnapshot: 'Rutina',
      sequenceNumber: id,
      startedAt: startedAt,
      lastModifiedAt: startedAt,
    ),
    totalSets: 2,
    completedSets: complete ? 2 : 1,
    skippedSets: 0,
  );
}

void main() {
  final tappedDays = <DateTime>[];
  var previous = 0;
  var next = 0;
  var today = 0;

  setUp(() {
    tappedDays.clear();
    previous = 0;
    next = 0;
    today = 0;
  });

  Future<void> pumpCalendar(WidgetTester tester) async {
    final sessions = groupByDay([
      session(1, DateTime(2026, 12, 5, 10), complete: true),
      session(2, DateTime(2026, 12, 6, 10), complete: false),
      session(3, DateTime(2026, 12, 10, 8), complete: true),
      session(4, DateTime(2026, 12, 10, 19), complete: false),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: HistoryCalendar(
              month: DateTime(2026, 12),
              today: DateTime(2026, 12, 6),
              sessionsByDay: sessions,
              selectedDay: null,
              onPreviousMonth: () => previous++,
              onNextMonth: () => next++,
              onToday: () => today++,
              onDayTap: tappedDays.add,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('muestra el mes y marca completas con punto e incompletas con '
      'anillo', (tester) async {
    await pumpCalendar(tester);

    expect(find.text('Diciembre 2026'), findsOneWidget);
    // Días 5 y 10 tienen una completa; días 6 y 10 tienen una incompleta.
    expect(find.byKey(const ValueKey('mark-complete')), findsNWidgets(2));
    expect(find.byKey(const ValueKey('mark-incomplete')), findsNWidgets(2));
  });

  testWidgets('tocar un día con entrenamientos avisa qué día es', (
    tester,
  ) async {
    await pumpCalendar(tester);

    await tester.tap(find.text('6'));
    await tester.pump();

    expect(tappedDays, [DateTime(2026, 12, 6)]);
  });

  testWidgets('tocar un día sin entrenamientos no hace nada', (tester) async {
    await pumpCalendar(tester);

    await tester.tap(find.text('15'));
    await tester.pump();

    expect(tappedDays, isEmpty);
  });

  testWidgets('los botones de mes anterior, siguiente y hoy responden', (
    tester,
  ) async {
    await pumpCalendar(tester);

    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.tap(find.byTooltip('Ir a hoy'));
    await tester.pump();

    expect(previous, 1);
    expect(next, 2);
    expect(today, 1);
  });
}
