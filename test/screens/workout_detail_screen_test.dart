import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/workout_detail_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_workout_repository.dart';

/// Abre el detalle desde una pantalla de partida, para poder comprobar que
/// al eliminar se vuelve atrás.
Future<FakeWorkoutRepository> pumpDetail(
  WidgetTester tester,
  WorkoutDetail workout,
) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repository = FakeWorkoutRepository(workout);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [workoutRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WorkoutDetailScreen(workoutId: 1),
                ),
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('una sesión incompleta muestra sus series y ofrece continuar', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      buildWorkout([
        buildExercise(1, 'Remo', [
          SetStatus.completed,
          SetStatus.skipped,
          SetStatus.pending,
        ]),
      ]),
    );

    expect(find.text('Entrenamiento #7'), findsOneWidget);
    expect(find.text('Rutina de prueba'), findsOneWidget);
    expect(find.text('Incompleta'), findsOneWidget);
    expect(find.textContaining('1 de 3 series realizadas'), findsOneWidget);
    expect(find.text('10 rep'), findsOneWidget);
    expect(find.text('Omitida'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('una sesión completa ofrece editar', (tester) async {
    await pumpDetail(
      tester,
      buildWorkout([
        buildExercise(1, 'Remo', [SetStatus.completed, SetStatus.completed]),
      ]),
    );

    expect(find.text('Completa'), findsOneWidget);
    expect(find.text('Editar'), findsOneWidget);
    expect(find.text('Continuar'), findsNothing);
  });

  testWidgets('eliminar pide confirmación, borra y vuelve atrás', (
    tester,
  ) async {
    final repository = await pumpDetail(
      tester,
      buildWorkout([
        buildExercise(1, 'Remo', [SetStatus.pending]),
      ]),
    );

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar entrenamiento'));
    await tester.pumpAndSettle();

    // Hasta confirmar no se borra nada.
    expect(repository.deletedWorkoutId, isNull);

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(repository.deletedWorkoutId, 1);
    expect(find.text('abrir'), findsOneWidget);
  });
}
