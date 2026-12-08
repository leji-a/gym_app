import 'package:gym_app/core/date_format.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:material_ui/material_ui.dart';

/// Una sesión en la lista del historial.
class WorkoutHistoryTile extends StatelessWidget {
  const WorkoutHistoryTile({
    super.key,
    required this.summary,
    required this.onTap,
  });

  final WorkoutSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final workout = summary.workout;
    final complete = summary.isComplete;
    final color = complete
        ? theme.colorScheme.primary
        : theme.colorScheme.tertiary;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        isThreeLine: true,
        leading: Icon(
          complete ? Icons.circle : Icons.circle_outlined,
          color: color,
        ),
        title: Text(
          '#${workout.sequenceNumber} · ${workout.routineNameSnapshot}',
        ),
        subtitle: Text(
          '${formatWeekdayShortDate(workout.startedAt)} · '
          '${formatTime(workout.startedAt)}\n'
          '${summary.completedSets} de ${summary.totalSets} series realizadas',
        ),
        trailing: Text(
          complete ? 'Completa' : 'Incompleta',
          style: theme.textTheme.labelMedium?.copyWith(color: color),
        ),
      ),
    );
  }
}
