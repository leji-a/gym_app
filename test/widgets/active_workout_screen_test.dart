import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/active_workout_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_workout_repository.dart';

const pending = SetStatus.pending;
const done = SetStatus.completed;
const skipped = SetStatus.skipped;

Future<FakeWorkoutRepository> pumpScreen(
  WidgetTester tester,
  WorkoutDetail detail,
) async {
  // Pantalla alta, para que todas las series queden a la vista.
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repository = FakeWorkoutRepository(detail);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [workoutRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(home: ActiveWorkoutScreen(workoutId: 1)),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('despliega el ejercicio que tiene la próxima serie pendiente', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      buildWorkout([
        buildExercise(1, 'Press de banca', [done]),
        buildExercise(2, 'Remo', [pending, pending]),
      ]),
    );

    expect(find.text('Press de banca'), findsOneWidget);
    expect(find.text('Remo'), findsOneWidget);
    // Solo se ven las series de "Remo": "Press de banca" está contraído.
    expect(find.text('Serie 1'), findsOneWidget);
    expect(find.text('Serie 2'), findsOneWidget);
  });

  testWidgets('tildar una serie la marca como hecha y se guarda', (
    tester,
  ) async {
    final repository = await pumpScreen(
      tester,
      buildWorkout([
        buildExercise(1, 'Remo', [pending, pending]),
      ]),
    );

    await tester.tap(find.byTooltip('Marcar como hecha').first);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Marcar pendiente'), findsOneWidget);
    expect(repository.detail.completedSets, 1);
  });

  testWidgets('solo un ejercicio queda desplegado a la vez', (tester) async {
    await pumpScreen(
      tester,
      buildWorkout([
        buildExercise(1, 'Remo', [pending]),
        buildExercise(2, 'Press', [pending, pending]),
      ]),
    );
    expect(find.text('Serie 2'), findsNothing);

    await tester.tap(find.text('Press'));
    await tester.pumpAndSettle();

    // Se abrió "Press" (con dos series) y se cerró "Remo" (con una).
    expect(find.text('Serie 1'), findsOneWidget);
    expect(find.text('Serie 2'), findsOneWidget);
  });

  testWidgets('omitir el ejercicio omite sus series pendientes', (
    tester,
  ) async {
    final repository = await pumpScreen(
      tester,
      buildWorkout([
        buildExercise(1, 'Remo', [pending, done]),
      ]),
    );

    await tester.tap(find.text('Omitir ejercicio'));
    await tester.pumpAndSettle();

    expect(repository.detail.exercises.first.sets.map((s) => s.status), [
      skipped,
      done,
    ]);
    expect(find.text('Reabrir omitidas'), findsOneWidget);
  });

  testWidgets('agregar una serie la suma al ejercicio', (tester) async {
    final repository = await pumpScreen(
      tester,
      buildWorkout([
        buildExercise(1, 'Remo', [pending, pending]),
      ]),
    );

    await tester.tap(find.text('Agregar serie'));
    await tester.pumpAndSettle();

    expect(repository.detail.exercises.first.sets, hasLength(3));
    expect(find.text('Serie 3'), findsOneWidget);
  });

  testWidgets('con todo hecho muestra "Entrenamiento completo"', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      buildWorkout([
        buildExercise(1, 'Remo', [done, done]),
      ]),
    );

    expect(find.text('Entrenamiento completo'), findsOneWidget);
    expect(find.text('En curso'), findsNothing);
  });

  testWidgets('si todo se omite avisa que la sesión sigue incompleta', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      buildWorkout([
        buildExercise(1, 'Remo', [skipped, skipped]),
      ]),
    );

    expect(find.text('En curso'), findsOneWidget);
    expect(find.textContaining('sigue incompleta'), findsOneWidget);
  });
}
