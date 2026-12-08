import 'dart:math' as math;

import 'package:gym_app/core/number_format.dart';
import 'package:gym_app/core/exercise_name.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/exercise_progress.dart';
import 'package:gym_app/models/workout_detail.dart';

/// Convierte un entrenamiento en una entrada por ejercicio, quedándose solo
/// con las series realizadas. Las pendientes y omitidas se descartan acá.
List<ExerciseEntry> entriesFromWorkout(WorkoutDetail workout) {
  return [
    for (final item in workout.exercises)
      ExerciseEntry(
        workoutId: workout.id,
        sequenceNumber: workout.workout.sequenceNumber,
        date: workout.workout.startedAt,
        name: item.exercise.nameSnapshot,
        measurementType: item.exercise.measurementType,
        weightMode: item.exercise.weightMode,
        sets: [
          for (final set in item.sets)
            if (set.status == SetStatus.completed)
              LoggedSet(
                weightKg: set.actualWeightKg,
                reps: set.actualReps,
                durationSeconds: set.actualDurationSeconds,
              ),
        ],
      ),
  ];
}

class _SessionDraft {
  _SessionDraft(this.entry);

  final ExerciseEntry entry;
  final List<LoggedSet> sets = [];
}

/// Arma el historial de cada ejercicio.
///
/// - Agrupa por nombre normalizado.
/// - Separa por forma de medir (no mezcla tipos de peso ni repeticiones con
///   duración).
/// - Une en una sola sesión las entradas del mismo entrenamiento.
/// - Ignora las entradas sin series realizadas.
///
/// Los ejercicios salen del más recientemente entrenado al más antiguo.
List<ExerciseHistory> buildExerciseHistories(Iterable<ExerciseEntry> entries) {
  final latestNames = <String, ({DateTime date, String name})>{};
  final grouped = <String, Map<ProgressVariant, Map<int, _SessionDraft>>>{};

  for (final entry in entries) {
    if (entry.sets.isEmpty) continue;
    final key = normalizeExerciseName(entry.name);
    if (key.isEmpty) continue;

    final latest = latestNames[key];
    if (latest == null || !entry.date.isBefore(latest.date)) {
      latestNames[key] = (date: entry.date, name: entry.name);
    }

    final variant = ProgressVariant(entry.measurementType, entry.weightMode);
    final draft = grouped
        .putIfAbsent(key, () => {})
        .putIfAbsent(variant, () => {})
        .putIfAbsent(entry.workoutId, () => _SessionDraft(entry));
    draft.sets.addAll(entry.sets);
  }

  final histories = <ExerciseHistory>[];
  grouped.forEach((key, byVariant) {
    final variants = [
      for (final item in byVariant.entries)
        VariantHistory(
          variant: item.key,
          sessions: _sortedSessions(item.value.values),
        ),
    ];
    variants.sort((a, b) {
      final byCount = b.sessions.length.compareTo(a.sessions.length);
      return byCount != 0 ? byCount : b.lastDate.compareTo(a.lastDate);
    });
    histories.add(
      ExerciseHistory(
        key: key,
        name: latestNames[key]!.name,
        variants: variants,
      ),
    );
  });

  histories.sort((a, b) {
    final byDate = b.lastDate.compareTo(a.lastDate);
    return byDate != 0 ? byDate : a.name.compareTo(b.name);
  });
  return histories;
}

List<ExerciseSession> _sortedSessions(Iterable<_SessionDraft> drafts) {
  final sessions = [
    for (final draft in drafts)
      ExerciseSession(
        workoutId: draft.entry.workoutId,
        sequenceNumber: draft.entry.sequenceNumber,
        date: draft.entry.date,
        sets: List.unmodifiable(draft.sets),
      ),
  ];
  sessions.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.sequenceNumber.compareTo(b.sequenceNumber);
  });
  return sessions;
}

/// Valor de una métrica para las series de una sesión, o null si esas series
/// no tienen el dato necesario. Un peso de 0 se considera "sin peso".
double? metricValue(ProgressMetric metric, List<LoggedSet> sets) {
  switch (metric) {
    case ProgressMetric.maxWeight:
      double? best;
      for (final set in sets) {
        final weight = set.weightKg;
        if (weight != null && weight > 0) {
          best = best == null ? weight : math.max(best, weight);
        }
      }
      return best;
    case ProgressMetric.volume:
      double? total;
      for (final set in sets) {
        final weight = set.weightKg;
        final reps = set.reps;
        if (weight != null && weight > 0 && reps != null) {
          total = (total ?? 0) + weight * reps;
        }
      }
      return total;
    case ProgressMetric.totalReps:
      double? total;
      for (final set in sets) {
        final reps = set.reps;
        if (reps != null) {
          total = (total ?? 0) + reps;
        }
      }
      return total;
    case ProgressMetric.bestReps:
      double? best;
      for (final set in sets) {
        final reps = set.reps;
        if (reps != null) {
          best = best == null
              ? reps.toDouble()
              : math.max(best, reps.toDouble());
        }
      }
      return best;
    case ProgressMetric.totalDuration:
      double? total;
      for (final set in sets) {
        final seconds = set.durationSeconds;
        if (seconds != null) {
          total = (total ?? 0) + seconds;
        }
      }
      return total;
    case ProgressMetric.longestDuration:
      double? best;
      for (final set in sets) {
        final seconds = set.durationSeconds;
        if (seconds != null) {
          best = best == null
              ? seconds.toDouble()
              : math.max(best, seconds.toDouble());
        }
      }
      return best;
  }
}

/// Métricas que se pueden graficar para una forma de medir: las propias de su
/// tipo que tengan datos en al menos una sesión. La primera es la sugerida.
List<ProgressMetric> availableMetrics(VariantHistory history) {
  final candidates = switch (history.variant.measurementType) {
    MeasurementType.reps => const [
      ProgressMetric.maxWeight,
      ProgressMetric.volume,
      ProgressMetric.totalReps,
      ProgressMetric.bestReps,
    ],
    MeasurementType.duration => const [
      ProgressMetric.totalDuration,
      ProgressMetric.longestDuration,
      ProgressMetric.maxWeight,
    ],
  };
  return [
    for (final metric in candidates)
      if (history.sessions.any((s) => metricValue(metric, s.sets) != null))
        metric,
  ];
}

/// Puntos del gráfico: una por sesión que tenga dato para la métrica,
/// de la más antigua a la más reciente.
List<ProgressPoint> seriesFor(VariantHistory history, ProgressMetric metric) {
  return [
    for (final session in history.sessions)
      if (metricValue(metric, session.sets) case final value?)
        ProgressPoint(
          date: session.date,
          workoutId: session.workoutId,
          sequenceNumber: session.sequenceNumber,
          value: value,
        ),
  ];
}

/// El punto de mayor valor. Si hay empate, el más antiguo (la primera vez que
/// se alcanzó esa marca). [points] no puede ser vacía.
ProgressPoint bestPoint(List<ProgressPoint> points) {
  var best = points.first;
  for (final point in points.skip(1)) {
    if (point.value > best.value) {
      best = point;
    }
  }
  return best;
}

/// "62.5 kg".
String formatMetricValue(double value, String unit) {
  return '${formatNumber(value)} $unit';
}

/// Cambio entre dos valores con signo: "+10 kg", "-5 kg", "0 kg".
String formatMetricChange(double from, double to, String unit) {
  final delta = ((to - from) * 100).round() / 100;
  final sign = delta > 0 ? '+' : (delta < 0 ? '-' : '');
  return '$sign${formatNumber(delta.abs())} $unit';
}
