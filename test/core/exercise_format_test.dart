import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/exercise_format.dart';
import 'package:gym_app/models/enums.dart';

void main() {
  group('describeExerciseTarget', () {
    test('ejercicio por repeticiones con peso total', () {
      expect(
        describeExerciseTarget(
          measurementType: MeasurementType.reps,
          sets: 4,
          reps: 6,
          weightKg: 55,
        ),
        '4 × 6 rep · 55 kg',
      );
    });

    test('ejercicio por tiempo, cada lado y sin peso', () {
      expect(
        describeExerciseTarget(
          measurementType: MeasurementType.duration,
          sets: 4,
          durationSeconds: 20,
          sideMode: SideMode.eachSide,
        ),
        '4 × 20 s · cada lado',
      );
    });

    test('peso por mano con decimales', () {
      expect(
        describeExerciseTarget(
          measurementType: MeasurementType.reps,
          sets: 4,
          reps: 8,
          weightKg: 17.5,
          weightMode: WeightMode.perHand,
        ),
        '4 × 8 rep · 17.5 kg por mano',
      );
    });

    test('ejercicio de peso corporal omite el peso', () {
      expect(
        describeExerciseTarget(
          measurementType: MeasurementType.reps,
          sets: 3,
          reps: 10,
        ),
        '3 × 10 rep',
      );
    });

    test('sin objetivo muestra solo las series', () {
      expect(
        describeExerciseTarget(measurementType: MeasurementType.reps, sets: 3),
        '3 series',
      );
    });

    test('peso por lado combinado con cada pierna', () {
      expect(
        describeExerciseTarget(
          measurementType: MeasurementType.reps,
          sets: 4,
          reps: 8,
          weightKg: 15,
          weightMode: WeightMode.perSide,
          sideMode: SideMode.eachLeg,
        ),
        '4 × 8 rep · 15 kg por lado · cada pierna',
      );
    });
  });
}
