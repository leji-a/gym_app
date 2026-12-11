import 'package:gym_app/core/exercise_format.dart';
import 'package:gym_app/models/exercise_settings.dart';
import 'package:gym_app/models/workout_exercise.dart';
import 'package:gym_app/models/workout_exercise_detail.dart';
import 'package:gym_app/models/workout_set.dart';
import 'package:gym_app/widgets/workout_set_row.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta de un ejercicio de la sesión: encabezado que se toca para
/// desplegarla y, desplegada, sus series.
///
/// Debe usarse dentro de un `ReorderableListView` con
/// `buildDefaultDragHandles: false`. El arrastre se inicia con pulsación
/// larga sobre el asa.
class WorkoutExerciseCard extends StatelessWidget {
  const WorkoutExerciseCard({
    super.key,
    required this.detail,
    required this.index,
    required this.expanded,
    required this.currentSetId,
    required this.onToggle,
    required this.onSetChanged,
    required this.onSetToggleDone,
    required this.onSetSkip,
    required this.onSetReopen,
    required this.onSetDelete,
    required this.onAddSet,
    required this.onSkipExercise,
    required this.onReopenExercise,
    this.settings = const ExerciseSettings(),
  });

  final WorkoutExerciseDetail detail;

  /// Posición en la lista (la necesita el asa de arrastre).
  final int index;
  final bool expanded;

  /// Id de la próxima serie a realizar en toda la sesión, o null.
  final int? currentSetId;
  final VoidCallback onToggle;
  final ValueChanged<WorkoutSet> onSetChanged;
  final ValueChanged<WorkoutSet> onSetToggleDone;
  final ValueChanged<WorkoutSet> onSetSkip;
  final ValueChanged<WorkoutSet> onSetReopen;
  final ValueChanged<WorkoutSet> onSetDelete;
  final VoidCallback onAddSet;
  final VoidCallback onSkipExercise;
  final VoidCallback onReopenExercise;

  /// Incrementos configurados; se pasan a cada serie.
  final ExerciseSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final exercise = detail.exercise;
    final hasCurrent =
        currentSetId != null && detail.sets.any((s) => s.id == currentSetId);
    final muted = textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: hasCurrent
            ? BorderSide(color: scheme.primary, width: 2)
            : BorderSide.none,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ReorderableDelayedDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.drag_handle),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: onToggle,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                exercise.nameSnapshot,
                                style: textTheme.titleSmall?.copyWith(
                                  decoration: detail.isSkipped
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              Text(_target(exercise), style: muted),
                              Text(_progress(), style: muted),
                            ],
                          ),
                        ),
                        if (detail.isDone)
                          Icon(Icons.check_circle, color: scheme.primary)
                        else if (detail.isSkipped)
                          Icon(
                            Icons.remove_circle_outline,
                            color: scheme.onSurfaceVariant,
                          ),
                        const SizedBox(width: 4),
                        AnimatedRotation(
                          turns: expanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: const Icon(Icons.expand_more),
                        ),
                        const SizedBox(width: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: _buildBody(context),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final notes = detail.exercise.notesSnapshot;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (notes != null && notes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              notes,
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final set in detail.sets)
          WorkoutSetRow(
            key: ValueKey(set.id),
            exercise: detail.exercise,
            set: set,
            isCurrent: set.id == currentSetId,
            canDelete: detail.sets.length > 1,
            onChanged: onSetChanged,
            onToggleDone: () => onSetToggleDone(set),
            onSkip: () => onSetSkip(set),
            onReopen: () => onSetReopen(set),
            onDelete: () => onSetDelete(set),
            settings: settings,
          ),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: onAddSet,
              icon: const Icon(Icons.add),
              label: const Text('Agregar serie'),
            ),
            if (detail.pendingCount > 0)
              TextButton.icon(
                onPressed: onSkipExercise,
                icon: const Icon(Icons.skip_next),
                label: const Text('Omitir ejercicio'),
              ),
            if (detail.skippedCount > 0)
              TextButton.icon(
                onPressed: onReopenExercise,
                icon: const Icon(Icons.undo),
                label: const Text('Reabrir omitidas'),
              ),
          ],
        ),
      ],
    );
  }

  String _target(WorkoutExercise exercise) {
    return describeExerciseTarget(
      measurementType: exercise.measurementType,
      sets: exercise.targetSets,
      reps: exercise.targetReps,
      durationSeconds: exercise.targetDurationSeconds,
      weightKg: exercise.targetWeightKg,
      weightMode: exercise.weightMode,
      sideMode: exercise.sideMode,
    );
  }

  String _progress() {
    final parts = ['${detail.completedCount} de ${detail.sets.length} series'];
    if (detail.skippedCount > 0) {
      parts.add(
        detail.skippedCount == 1
            ? '1 omitida'
            : '${detail.skippedCount} omitidas',
      );
    }
    return parts.join(' · ');
  }
}
