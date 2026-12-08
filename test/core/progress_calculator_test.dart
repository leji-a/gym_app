import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/progress_calculator.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/exercise_progress.dart';

import '../helpers/fake_workout_repository.dart';

ExerciseEntry entry({
  int workoutId = 1,
  required DateTime date,
  String name = 'Sentadilla',
  MeasurementType type = MeasurementType.reps,
  WeightMode mode = WeightMode.total,
  List<LoggedSet> sets = const [LoggedSet(weightKg: 50, reps: 5)],
}) {
  return ExerciseEntry(
    workoutId: workoutId,
    sequenceNumber: workoutId,
    date: date,
    name: name,
    measurementType: type,
    weightMode: mode,
    sets: sets,
  );
}

VariantHistory variantOf(
  MeasurementType type,
  List<List<LoggedSet>> sessionSets,
) {
  return VariantHistory(
    variant: ProgressVariant(type, WeightMode.total),
    sessions: [
      for (var i = 0; i < sessionSets.length; i++)
        ExerciseSession(
          workoutId: i + 1,
          sequenceNumber: i + 1,
          date: DateTime(2026, 12, i + 1),
          sets: sessionSets[i],
        ),
    ],
  );
}

void main() {
  group('metricValue', () {
    test('con peso y repeticiones', () {
      const sets = [
        LoggedSet(weightKg: 60, reps: 5),
        LoggedSet(weightKg: 62.5, reps: 3),
        LoggedSet(weightKg: 0, reps: 10),
      ];

      expect(metricValue(ProgressMetric.maxWeight, sets), 62.5);
      // 60*5 + 62.5*3; la serie con 0 kg no cuenta como peso.
      expect(metricValue(ProgressMetric.volume, sets), 487.5);
      expect(metricValue(ProgressMetric.totalReps, sets), 18);
      expect(metricValue(ProgressMetric.bestReps, sets), 10);
    });

    test('con duración', () {
      const sets = [
        LoggedSet(durationSeconds: 45),
        LoggedSet(durationSeconds: 60),
      ];

      expect(metricValue(ProgressMetric.totalDuration, sets), 105);
      expect(metricValue(ProgressMetric.longestDuration, sets), 60);
      expect(metricValue(ProgressMetric.maxWeight, sets), isNull);
    });

    test('sin el dato necesario devuelve null', () {
      const sets = [LoggedSet(reps: 10)];

      expect(metricValue(ProgressMetric.maxWeight, sets), isNull);
      expect(metricValue(ProgressMetric.volume, sets), isNull);
      expect(metricValue(ProgressMetric.totalDuration, sets), isNull);
      expect(metricValue(ProgressMetric.totalReps, const []), isNull);
    });
  });

  test('availableMetrics ofrece solo las métricas con datos', () {
    final weighted = variantOf(MeasurementType.reps, [
      [const LoggedSet(weightKg: 50, reps: 5)],
    ]);
    final bodyweight = variantOf(MeasurementType.reps, [
      [const LoggedSet(reps: 10)],
    ]);
    final timed = variantOf(MeasurementType.duration, [
      [const LoggedSet(durationSeconds: 45)],
    ]);

    expect(availableMetrics(weighted), [
      ProgressMetric.maxWeight,
      ProgressMetric.volume,
      ProgressMetric.totalReps,
      ProgressMetric.bestReps,
    ]);
    expect(availableMetrics(bodyweight), [
      ProgressMetric.totalReps,
      ProgressMetric.bestReps,
    ]);
    expect(availableMetrics(timed), [
      ProgressMetric.totalDuration,
      ProgressMetric.longestDuration,
    ]);
  });

  test('seriesFor salta las sesiones sin dato y conserva el orden', () {
    final history = variantOf(MeasurementType.reps, [
      [const LoggedSet(weightKg: 50, reps: 5)],
      [const LoggedSet(reps: 8)],
      [const LoggedSet(weightKg: 55, reps: 5)],
    ]);

    final points = seriesFor(history, ProgressMetric.maxWeight);

    expect(points.map((p) => p.value), [50, 55]);
    expect(points.map((p) => p.sequenceNumber), [1, 3]);
  });

  test('bestPoint devuelve el mayor y, en empate, el más antiguo', () {
    ProgressPoint point(int seq, double value) {
      return ProgressPoint(
        date: DateTime(2026, 12, seq),
        workoutId: seq,
        sequenceNumber: seq,
        value: value,
      );
    }

    final best = bestPoint([point(1, 50), point(2, 60), point(3, 60)]);

    expect(best.sequenceNumber, 2);
  });

  test('formatea valores y cambios', () {
    expect(formatMetricValue(62.5, 'kg'), '62.5 kg');
    expect(formatMetricChange(50, 60, 'kg'), '+10 kg');
    expect(formatMetricChange(60, 55, 'kg'), '-5 kg');
    expect(formatMetricChange(5, 5, 'rep'), '0 rep');
  });

  test('ProgressVariant describe cómo se mide', () {
    expect(
      const ProgressVariant(MeasurementType.reps, WeightMode.perHand).label,
      'Repeticiones · peso por mano',
    );
    expect(
      const ProgressVariant(MeasurementType.duration, WeightMode.total).label,
      'Duración · peso total',
    );
  });

  group('buildExerciseHistories', () {
    test('agrupa por nombre normalizado y usa el nombre más reciente', () {
      final histories = buildExerciseHistories([
        entry(workoutId: 1, date: DateTime(2026, 12, 1), name: 'Sentadilla'),
        entry(workoutId: 2, date: DateTime(2026, 12, 3), name: ' sentadilla '),
        entry(workoutId: 3, date: DateTime(2026, 12, 5), name: 'SENTADILLA'),
      ]);

      expect(histories, hasLength(1));
      expect(histories.single.name, 'SENTADILLA');
      expect(histories.single.sessionCount, 3);
    });

    test('no mezcla tipos de peso: cada uno es una variante aparte', () {
      final histories = buildExerciseHistories([
        entry(workoutId: 1, date: DateTime(2026, 12, 1), name: 'Curl'),
        entry(workoutId: 2, date: DateTime(2026, 12, 2), name: 'Curl'),
        entry(
          workoutId: 3,
          date: DateTime(2026, 12, 3),
          name: 'Curl',
          mode: WeightMode.perHand,
        ),
      ]);

      final variants = histories.single.variants;
      expect(variants, hasLength(2));
      // La más usada primero.
      expect(variants.first.variant.weightMode, WeightMode.total);
      expect(variants.first.sessions, hasLength(2));
      expect(variants.last.variant.weightMode, WeightMode.perHand);
    });

    test('une las entradas del mismo entrenamiento en una sola sesión', () {
      final histories = buildExerciseHistories([
        entry(workoutId: 1, date: DateTime(2026, 12, 1)),
        entry(workoutId: 1, date: DateTime(2026, 12, 1)),
      ]);

      final sessions = histories.single.variants.single.sessions;
      expect(sessions, hasLength(1));
      expect(sessions.single.sets, hasLength(2));
    });

    test('ordena las sesiones de la más antigua a la más reciente', () {
      final histories = buildExerciseHistories([
        entry(workoutId: 3, date: DateTime(2026, 12, 5)),
        entry(workoutId: 1, date: DateTime(2026, 12, 1)),
        entry(workoutId: 2, date: DateTime(2026, 12, 3)),
      ]);

      final sessions = histories.single.variants.single.sessions;
      expect(sessions.map((s) => s.sequenceNumber), [1, 2, 3]);
    });

    test('ignora las entradas sin series realizadas', () {
      final histories = buildExerciseHistories([
        entry(date: DateTime(2026, 12, 1), sets: const []),
      ]);

      expect(histories, isEmpty);
    });

    test('ordena los ejercicios del más reciente al más antiguo', () {
      final histories = buildExerciseHistories([
        entry(workoutId: 1, date: DateTime(2026, 12, 2), name: 'Press'),
        entry(workoutId: 2, date: DateTime(2026, 12, 6), name: 'Remo'),
      ]);

      expect(histories.map((h) => h.name), ['Remo', 'Press']);
    });
  });

  test('entriesFromWorkout se queda solo con las series realizadas', () {
    final workout = buildWorkout([
      buildExercise(1, 'Remo', [
        SetStatus.completed,
        SetStatus.skipped,
        SetStatus.pending,
      ]),
      buildExercise(2, 'Press', [SetStatus.pending]),
    ]);

    final entries = entriesFromWorkout(workout);

    expect(entries, hasLength(2));
    expect(entries[0].name, 'Remo');
    expect(entries[0].sets, hasLength(1));
    expect(entries[0].sets.single.reps, 10);
    expect(entries[0].workoutId, workout.id);
    expect(entries[0].date, workout.workout.startedAt);
    expect(entries[1].sets, isEmpty);

    // Y el ejercicio sin series hechas no aparece en el historial.
    final histories = buildExerciseHistories(entries);
    expect(histories.map((h) => h.name), ['Remo']);
  });

  test('conserva las tildes: "Búlgaras" y "Bulgaras" son distintos', () {
    final histories = buildExerciseHistories([
      entry(workoutId: 1, date: DateTime(2026, 12, 1), name: 'Búlgaras'),
      entry(workoutId: 2, date: DateTime(2026, 12, 2), name: 'Bulgaras'),
    ]);

    expect(histories, hasLength(2));
  });
}
