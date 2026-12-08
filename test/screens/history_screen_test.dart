import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/history_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_workout_repository.dart';

Future<void> pumpHistory(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repository = FakeWorkoutRepository(
    buildWorkout([
      buildExercise(1, 'Remo', [SetStatus.completed, SetStatus.pending]),
    ]),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [workoutRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(home: HistoryScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lista las sesiones con su número, estado y progreso', (
    tester,
  ) async {
    await pumpHistory(tester);

    expect(find.text('#7 · Rutina de prueba'), findsOneWidget);
    expect(find.text('Incompleta'), findsOneWidget);
    expect(find.textContaining('1 de 2 series realizadas'), findsOneWidget);
    expect(find.text('Todos los entrenamientos (1)'), findsOneWidget);
  });

  testWidgets('tocar una sesión abre su detalle', (tester) async {
    await pumpHistory(tester);

    await tester.tap(find.text('#7 · Rutina de prueba'));
    await tester.pumpAndSettle();

    expect(find.text('Entrenamiento #7'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
  });
}
