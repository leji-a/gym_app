import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/routine.dart';
import 'package:gym_app/models/routine_exercise.dart';

void main() {
  const base = RoutineExercise(
    id: 1,
    routineId: 2,
    name: 'Sentadillas',
    position: 3,
    measurementType: MeasurementType.reps,
    targetSets: 4,
    targetReps: 6,
    targetWeightKg: 55,
    notes: 'pausa',
  );

  group('RoutineExercise.copyWith', () {
    test('sin argumentos conserva todos los campos', () {
      expect(base.copyWith().toMap(), base.toMap());
    });

    test('cambia solo los campos indicados', () {
      final copy = base.copyWith(name: 'Búlgaras', targetSets: 5);

      expect(copy.name, 'Búlgaras');
      expect(copy.targetSets, 5);
      expect(copy.targetReps, 6);
      expect(copy.targetWeightKg, 55);
      expect(copy.notes, 'pausa');
    });

    test('permite dejar vacío un valor opcional', () {
      final copy = base.copyWith(targetWeightKg: () => null, notes: () => null);

      expect(copy.targetWeightKg, isNull);
      expect(copy.notes, isNull);
      expect(copy.targetReps, 6);
    });
  });

  group('Routine.copyWith', () {
    test('cambia nombre, fecha y posición', () {
      final routine = Routine(
        id: 1,
        name: 'Piernas',
        createdAt: DateTime(2026, 12, 5),
        updatedAt: DateTime(2026, 12, 5),
        position: 0,
      );

      final copy = routine.copyWith(
        name: 'Piernas v2',
        updatedAt: DateTime(2026, 12, 6),
        position: 2,
      );

      expect(copy.id, 1);
      expect(copy.name, 'Piernas v2');
      expect(copy.createdAt, DateTime(2026, 12, 5));
      expect(copy.updatedAt, DateTime(2026, 12, 6));
      expect(copy.position, 2);
    });
  });
}
