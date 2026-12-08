import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/exercise_progress.dart';
import 'package:gym_app/providers/progress_provider.dart';
import 'package:gym_app/screens/progress_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'exercise_progress_screen_test.dart' show FakeHistoriesNotifier;

ExerciseHistory history(String key, String name, int sessions) {
  return ExerciseHistory(
    key: key,
    name: name,
    variants: [
      VariantHistory(
        variant: const ProgressVariant(MeasurementType.reps, WeightMode.total),
        sessions: [
          for (var i = 1; i <= sessions; i++)
            ExerciseSession(
              workoutId: i,
              sequenceNumber: i,
              date: DateTime(2026, 12, i),
              sets: [LoggedSet(weightKg: 50.0 + i, reps: 5)],
            ),
        ],
      ),
    ],
  );
}

Future<void> pumpProgress(
  WidgetTester tester,
  List<ExerciseHistory> histories,
) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        exerciseHistoriesProvider.overrideWith(
          () => FakeHistoriesNotifier(histories),
        ),
      ],
      child: const MaterialApp(home: ProgressScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lista los ejercicios con su cantidad de sesiones', (
    tester,
  ) async {
    await pumpProgress(tester, [
      history('sentadilla', 'Sentadilla', 3),
      history('dominadas', 'Dominadas', 1),
    ]);

    expect(find.text('Sentadilla'), findsOneWidget);
    expect(find.text('Dominadas'), findsOneWidget);
    expect(find.text('3 sesiones · última: 3 dic 2026'), findsOneWidget);
    expect(find.text('1 sesión · última: 1 dic 2026'), findsOneWidget);
  });

  testWidgets('el buscador ignora mayúsculas y tildes', (tester) async {
    await pumpProgress(tester, [
      history('sentadilla', 'Sentadilla', 3),
      history('dominadas', 'Dominadas', 1),
    ]);

    await tester.enterText(find.byType(TextField), 'DOMINÁDA');
    await tester.pumpAndSettle();

    expect(find.text('Dominadas'), findsOneWidget);
    expect(find.text('Sentadilla'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();

    expect(find.text('Sin resultados'), findsOneWidget);
  });

  testWidgets('sin ejercicios muestra un mensaje', (tester) async {
    await pumpProgress(tester, const []);

    expect(find.text('Todavía no hay progreso para mostrar'), findsOneWidget);
  });

  testWidgets('tocar un ejercicio abre su gráfico', (tester) async {
    await pumpProgress(tester, [history('sentadilla', 'Sentadilla', 3)]);

    await tester.tap(find.text('Sentadilla'));
    await tester.pumpAndSettle();

    expect(find.text('Sesiones (3)'), findsOneWidget);
  });
}
