import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/exercise_settings.dart';
import 'package:gym_app/models/workout_exercise.dart';
import 'package:gym_app/models/workout_set.dart';
import 'package:gym_app/widgets/number_stepper.dart';
import 'package:material_ui/material_ui.dart';

enum _SetAction { skip, reopen, delete }

/// Una serie dentro de un ejercicio de la sesión: valores editables, botón
/// de tilde y menú de opciones. Cada cambio se informa de inmediato.
class WorkoutSetRow extends StatelessWidget {
  const WorkoutSetRow({
    super.key,
    required this.exercise,
    required this.set,
    required this.isCurrent,
    required this.canDelete,
    required this.onChanged,
    required this.onToggleDone,
    required this.onSkip,
    required this.onReopen,
    required this.onDelete,
    this.settings = const ExerciseSettings(),
  });

  final WorkoutExercise exercise;
  final WorkoutSet set;

  /// Es la próxima serie a realizar: se resalta con un borde.
  final bool isCurrent;
  final bool canDelete;
  final ValueChanged<WorkoutSet> onChanged;
  final VoidCallback onToggleDone;
  final VoidCallback onSkip;
  final VoidCallback onReopen;
  final VoidCallback onDelete;

  /// Incrementos configurados para los botones + y −.
  final ExerciseSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDone = set.status == SetStatus.completed;
    final isSkipped = set.status == SetStatus.skipped;
    final isReps = exercise.measurementType == MeasurementType.reps;
    // Un ejercicio agregado durante la sesión no tiene objetivo de peso:
    // igual se muestra el campo para poder cargarlo.
    final showWeight =
        exercise.routineExerciseId == null ||
        exercise.targetWeightKg != null ||
        set.actualWeightKg != null;

    final weightLabel = switch (exercise.weightMode) {
      WeightMode.total => 'Peso',
      WeightMode.perHand => 'Peso/mano',
      WeightMode.perSide => 'Peso/lado',
    };
    final statusText = switch (set.status) {
      SetStatus.completed => 'Realizada',
      SetStatus.skipped => 'Omitida',
      SetStatus.pending => isCurrent ? 'Siguiente' : null,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
      decoration: BoxDecoration(
        color: isDone
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrent ? scheme.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Serie ${set.setNumber}', style: theme.textTheme.titleSmall),
              if (statusText != null) ...[
                const SizedBox(width: 8),
                Text(
                  statusText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isCurrent ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const Spacer(),
              PopupMenuButton<_SetAction>(
                tooltip: 'Más opciones',
                onSelected: (action) {
                  switch (action) {
                    case _SetAction.skip:
                      onSkip();
                    case _SetAction.reopen:
                      onReopen();
                    case _SetAction.delete:
                      onDelete();
                  }
                },
                itemBuilder: (context) => <PopupMenuEntry<_SetAction>>[
                  if (!isSkipped)
                    const PopupMenuItem(
                      value: _SetAction.skip,
                      child: Text('Omitir serie'),
                    ),
                  if (set.status != SetStatus.pending)
                    const PopupMenuItem(
                      value: _SetAction.reopen,
                      child: Text('Marcar pendiente'),
                    ),
                  if (canDelete)
                    const PopupMenuItem(
                      value: _SetAction.delete,
                      child: Text('Eliminar serie'),
                    ),
                ],
              ),
              if (isDone)
                IconButton.filled(
                  tooltip: 'Marcar pendiente',
                  icon: const Icon(Icons.check),
                  onPressed: onToggleDone,
                )
              else
                IconButton.outlined(
                  tooltip: 'Marcar como hecha',
                  icon: const Icon(Icons.check),
                  onPressed: onToggleDone,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Opacity(
            opacity: isSkipped ? 0.5 : 1,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (showWeight)
                    NumberStepper(
                      key: const ValueKey('weight'),
                      label: weightLabel,
                      unit: 'kg',
                      value: set.actualWeightKg,
                      step: settings.weightStepKg,
                      allowDecimals: true,
                      allowEmpty: true,
                      onChanged: (value) {
                        onChanged(set.copyWith(actualWeightKg: () => value));
                      },
                    ),
                  if (isReps)
                    NumberStepper(
                      key: const ValueKey('reps'),
                      label: 'Reps',
                      value: set.actualReps?.toDouble(),
                      step: settings.repsStep,
                      onChanged: (value) {
                        if (value == null) return;
                        onChanged(
                          set.copyWith(actualReps: () => value.round()),
                        );
                      },
                    )
                  else
                    NumberStepper(
                      key: const ValueKey('duration'),
                      label: 'Tiempo',
                      unit: 's',
                      value: set.actualDurationSeconds?.toDouble(),
                      step: settings.durationStepSeconds,
                      onChanged: (value) {
                        if (value == null) return;
                        onChanged(
                          set.copyWith(
                            actualDurationSeconds: () => value.round(),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
