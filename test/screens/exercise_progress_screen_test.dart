import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/exercise_progress.dart';
import 'package:gym_app/providers/progress_provider.dart';
import 'package:gym_app/screens/exercise_progress_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Notifier con datos fijos, sin base de datos.
class FakeHistoriesNotifier extends ExerciseHistoriesNotifier {
  FakeHistoriesNotifier(this.histories);

  final List<ExerciseHistory> histories;

  @override
  Future<List<ExerciseHistory>> build() async => histories;
}

ExerciseSession session(int seq, List<LoggedSet> sets) {
  return ExerciseSession(
    workoutId: seq,
    sequenceNumber: seq,
    date: DateTime(2026, 12, seq),
    sets: sets,
  );
}

ExerciseHistory sentadilla({bool withSecondVariant = false}) {
  return ExerciseHistory(
    key: 'sentadilla',
    name: 'Sentadilla',
    variants: [
      VariantHistory(
        variant: const ProgressVariant(MeasurementType.reps, WeightMode.total),
        sessions: [
          session(1, const [
            LoggedSet(weightKg: 50, reps: 5),
            LoggedSet(weightKg: 50, reps: 5),
          ]),
          session(2, const [
            LoggedSet(weightKg: 55, reps: 5),
            LoggedSet(weightKg: 55, reps: 5),
            LoggedSet(weightKg: 55, reps: 5),
          ]),
          session(3, const [
            LoggedSet(weightKg: 60, reps: 5),
            LoggedSet(weightKg: 60, reps: 5),
            LoggedSet(weightKg: 60, reps: 5),
          ]),
        ],
      ),
      if (withSecondVariant)
        VariantHistory(
          variant: const ProgressVariant(
            MeasurementType.reps,
            WeightMode.perHand,
          ),
          sessions: [
            session(4, const [LoggedSet(weightKg: 20, reps: 8)]),
            session(5, const [LoggedSet(weightKg: 24, reps: 8)]),
          ],
        ),
    ],
  );
}

Future<void> pumpExercise(
  WidgetTester tester,
  List<ExerciseHistory> histories, {
  String historyKey = 'sentadilla',
}) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        exerciseHistoriesProvider.overrideWith(
          () => FakeHistoriesNotifier(histories),
        ),
      ],
      child: MaterialApp(home: ExerciseProgressScreen(historyKey: historyKey)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra las métricas, el cambio y las sesiones', (tester) async {
    await pumpExercise(tester, [sentadilla()]);

    expect(find.text('Sentadilla'), findsOneWidget);
    expect(find.text('Peso máximo'), findsOneWidget);
    expect(find.text('Volumen'), findsOneWidget);
    expect(find.text('Repeticiones totales'), findsOneWidget);
    expect(find.text('Mejor serie'), findsOneWidget);
    expect(find.text('Cambio desde la primera sesión: +10 kg'), findsOneWidget);
    expect(find.text('Sesiones (3)'), findsOneWidget);
    expect(find.text('50 kg × 5 rep  ·  50 kg × 5 rep'), findsOneWidget);
  });

  testWidgets('cambiar de métrica actualiza el gráfico', (tester) async {
    await pumpExercise(tester, [sentadilla()]);

    await tester.tap(find.text('Repeticiones totales'));
    await tester.pumpAndSettle();

    // 10 repeticiones la primera sesión, 15 la última.
    expect(find.text('Cambio desde la primera sesión: +5 rep'), findsOneWidget);
  });

  testWidgets('las formas de medir distintas no se mezclan', (tester) async {
    await pumpExercise(tester, [sentadilla(withSecondVariant: true)]);

    expect(find.text('Repeticiones · peso total'), findsOneWidget);
    expect(find.text('Repeticiones · peso por mano'), findsOneWidget);
    expect(find.text('Sesiones (3)'), findsOneWidget);

    await tester.tap(find.text('Repeticiones · peso por mano'));
    await tester.pumpAndSettle();

    expect(find.text('Sesiones (2)'), findsOneWidget);
    expect(find.text('Cambio desde la primera sesión: +4 kg'), findsOneWidget);
  });

  testWidgets('un ejercicio sin datos avisa que no hay nada', (tester) async {
    await pumpExercise(tester, [sentadilla()], historyKey: 'inexistente');

    expect(find.text('No hay datos para este ejercicio'), findsOneWidget);
  });
}
