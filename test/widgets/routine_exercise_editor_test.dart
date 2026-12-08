import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/routine_exercise.dart';
import 'package:gym_app/widgets/number_stepper.dart';
import 'package:gym_app/widgets/routine_exercise_editor.dart';
import 'package:material_ui/material_ui.dart';

/// Si el constructor de RoutineExercise difiere, se ajusta solo aquí
/// (copiá los argumentos de test/models/routine_copy_with_test.dart).
RoutineExercise buildExercise() {
  return const RoutineExercise(
    id: 1,
    routineId: 1,
    position: 0,
    name: 'Sentadillas',
    measurementType: MeasurementType.reps,
    targetSets: 4,
    targetReps: 6,
    targetDurationSeconds: null,
    targetWeightKg: 55,
    weightMode: WeightMode.total,
    sideMode: SideMode.none,
    notes: null,
  );
}

void main() {
  Widget host({
    required bool expanded,
    required VoidCallback onToggle,
    VoidCallback? onDelete,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: ReorderableListView(
          buildDefaultDragHandles: false,
          onReorderItem: (oldIndex, newIndex) {},
          children: [
            RoutineExerciseEditor(
              key: const ValueKey(1),
              exercise: buildExercise(),
              index: 0,
              expanded: expanded,
              onToggleExpanded: onToggle,
              onChanged: (_) {},
              onDelete: onDelete ?? () {},
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('contraído muestra el nombre y el resumen, sin controles', (
    tester,
  ) async {
    await tester.pumpWidget(host(expanded: false, onToggle: () {}));

    expect(find.text('Sentadillas'), findsOneWidget);
    expect(find.textContaining('4 × 6'), findsOneWidget);
    expect(find.byType(NumberStepper), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byTooltip('Expandir ejercicio'), findsOneWidget);
  });

  testWidgets('expandido muestra los campos y el botón de eliminar', (
    tester,
  ) async {
    await tester.pumpWidget(host(expanded: true, onToggle: () {}));
    await tester.pumpAndSettle();

    expect(find.byType(NumberStepper), findsNWidgets(3));
    expect(find.text('Eliminar ejercicio'), findsOneWidget);
    expect(find.byTooltip('Contraer ejercicio'), findsOneWidget);
  });

  testWidgets('tocar la flecha o el resumen avisa del cambio', (tester) async {
    var toggles = 0;
    await tester.pumpWidget(host(expanded: false, onToggle: () => toggles++));

    await tester.tap(find.byTooltip('Expandir ejercicio'));
    await tester.pump();
    expect(toggles, 1);

    await tester.tap(find.text('Sentadillas'));
    await tester.pump();
    expect(toggles, 2);
  });

  testWidgets('eliminar avisa desde el ejercicio expandido', (tester) async {
    var deletes = 0;
    await tester.pumpWidget(
      host(expanded: true, onToggle: () {}, onDelete: () => deletes++),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Eliminar ejercicio'));
    await tester.tap(find.text('Eliminar ejercicio'));
    await tester.pump();

    expect(deletes, 1);
  });
}
