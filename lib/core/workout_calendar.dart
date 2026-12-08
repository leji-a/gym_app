import 'package:gym_app/core/calendar_grid.dart';
import 'package:gym_app/models/workout_summary.dart';

/// Agrupa los entrenamientos por el día en que empezaron (hora local).
///
/// Dentro de cada día se conserva el orden recibido.
Map<DateTime, List<WorkoutSummary>> groupByDay(List<WorkoutSummary> summaries) {
  final byDay = <DateTime, List<WorkoutSummary>>{};
  for (final summary in summaries) {
    final day = dateOnly(summary.workout.startedAt);
    byDay.putIfAbsent(day, () => []).add(summary);
  }
  return byDay;
}
