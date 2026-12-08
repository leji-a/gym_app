import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_workout_repository.dart';

Future<void> pumpHome(WidgetTester tester, FakeWorkoutRepository repo) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [workoutRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: HomeScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ofrece continuar una sesión incompleta', (tester) async {
    final repo = FakeWorkoutRepository(
      buildWorkout([
        buildExercise(1, 'Remo', [SetStatus.completed, SetStatus.pending]),
      ]),
    );

    await pumpHome(tester, repo);

    expect(find.text('Continuar sesión incompleta'), findsOneWidget);
    expect(find.textContaining('1 de 2 series realizadas'), findsOneWidget);
    expect(find.text('Iniciar entrenamiento'), findsOneWidget);
  });

  testWidgets('sin sesiones incompletas no ofrece continuar', (tester) async {
    final repo = FakeWorkoutRepository(
      buildWorkout([
        buildExercise(1, 'Remo', [SetStatus.completed]),
      ]),
    );

    await pumpHome(tester, repo);

    expect(find.text('Continuar sesión incompleta'), findsNothing);
    expect(find.text('Iniciar entrenamiento'), findsOneWidget);
  });
}
