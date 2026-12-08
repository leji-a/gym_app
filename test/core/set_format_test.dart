import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/set_format.dart';
import 'package:gym_app/models/enums.dart';

void main() {
  test('peso y repeticiones', () {
    expect(
      describeSetResult(
        measurementType: MeasurementType.reps,
        weightKg: 55,
        reps: 5,
      ),
      '55 kg × 5 rep',
    );
  });

  test('el tipo de peso se indica en el texto', () {
    expect(
      describeSetResult(
        measurementType: MeasurementType.reps,
        weightKg: 17.5,
        reps: 8,
        weightMode: WeightMode.perHand,
      ),
      '17.5 kg por mano × 8 rep',
    );
    expect(
      describeSetResult(
        measurementType: MeasurementType.reps,
        weightKg: 20,
        reps: 6,
        weightMode: WeightMode.perSide,
      ),
      '20 kg por lado × 6 rep',
    );
  });

  test('solo repeticiones (peso corporal)', () {
    expect(
      describeSetResult(measurementType: MeasurementType.reps, reps: 12),
      '12 rep',
    );
  });

  test('duración', () {
    expect(
      describeSetResult(
        measurementType: MeasurementType.duration,
        durationSeconds: 45,
      ),
      '45 s',
    );
    expect(
      describeSetResult(
        measurementType: MeasurementType.duration,
        weightKg: 10,
        durationSeconds: 30,
      ),
      '10 kg × 30 s',
    );
  });

  test('solo peso', () {
    expect(
      describeSetResult(measurementType: MeasurementType.reps, weightKg: 60),
      '60 kg',
    );
  });

  test('sin ningún valor devuelve un guion', () {
    expect(describeSetResult(measurementType: MeasurementType.reps), '—');
  });
}
