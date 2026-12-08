import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/date_format.dart';
import 'package:gym_app/core/exercise_format.dart';
import 'package:gym_app/core/set_format.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/models/workout_exercise_detail.dart';
import 'package:gym_app/models/workout_set.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/active_workout_screen.dart';
import 'package:gym_app/widgets/confirm_dialog.dart';
import 'package:gym_app/widgets/placeholder_view.dart';
import 'package:gym_app/widgets/run_guarded.dart';
import 'package:material_ui/material_ui.dart';

enum _DetailAction { delete }

/// Detalle de una sesión del historial: estado, ejercicios y series.
class WorkoutDetailScreen extends ConsumerWidget {
  const WorkoutDetailScreen({super.key, required this.workoutId});

  final int workoutId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workout = ref.watch(workoutProvider(workoutId));
    final detail = workout.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          detail == null
              ? 'Entrenamiento'
              : 'Entrenamiento #${detail.workout.sequenceNumber}',
        ),
        actions: [
          if (detail != null)
            PopupMenuButton<_DetailAction>(
              tooltip: 'Más opciones',
              onSelected: (_) => _confirmDelete(context, ref, detail),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _DetailAction.delete,
                  child: Text('Eliminar entrenamiento'),
                ),
              ],
            ),
        ],
      ),
      body: workout.when(
        skipError: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => PlaceholderView(
          icon: Icons.error_outline,
          title: 'No se pudo abrir el entrenamiento',
          message: '$error',
        ),
        data: (detail) => _DetailBody(detail: detail),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    WorkoutDetail detail,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Eliminar entrenamiento',
      message:
          'Se eliminará el entrenamiento #${detail.workout.sequenceNumber} '
          'con todas sus series. Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed || !context.mounted) return;

    final navigator = Navigator.of(context);
    await runGuarded(context, () async {
      await ref.read(workoutRepositoryProvider).deleteWorkout(workoutId);
      ref.invalidate(workoutSummariesProvider);
      navigator.pop();
    });
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail});

  final WorkoutDetail detail;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _HeaderCard(detail: detail),
        const SizedBox(height: 12),
        for (final exercise in detail.exercises)
          _ExerciseCard(exercise: exercise),
      ],
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.detail});

  final WorkoutDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final workout = detail.workout;
    final complete = detail.isComplete;
    final color = complete ? scheme.primary : scheme.tertiary;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final skipped = detail.skippedSets;
    final skippedText = skipped == 0
        ? ''
        : (skipped == 1 ? ' · 1 omitida' : ' · $skipped omitidas');

    void open() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ActiveWorkoutScreen(workoutId: detail.id),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              workout.routineNameSnapshot,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${formatFullDate(workout.startedAt)} · '
              '${formatTime(workout.startedAt)}',
              style: muted,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  complete ? Icons.circle : Icons.circle_outlined,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 6),
                Text(
                  complete ? 'Completa' : 'Incompleta',
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${detail.completedSets} de ${detail.totalSets} series '
              'realizadas$skippedText',
              style: muted,
            ),
            const SizedBox(height: 12),
            if (complete)
              OutlinedButton.icon(
                onPressed: open,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar'),
              )
            else
              FilledButton.icon(
                onPressed: open,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Continuar'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise});

  final WorkoutExerciseDetail exercise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final data = exercise.exercise;
    final notes = data.notesSnapshot;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(data.nameSnapshot, style: theme.textTheme.titleSmall),
            Text(
              describeExerciseTarget(
                measurementType: data.measurementType,
                sets: data.targetSets,
                reps: data.targetReps,
                durationSeconds: data.targetDurationSeconds,
                weightKg: data.targetWeightKg,
                weightMode: data.weightMode,
                sideMode: data.sideMode,
              ),
              style: muted,
            ),
            if (notes != null && notes.isNotEmpty)
              Text(notes, style: muted?.copyWith(fontStyle: FontStyle.italic)),
            const SizedBox(height: 8),
            for (final set in exercise.sets)
              _SetLine(exercise: exercise, set: set),
          ],
        ),
      ),
    );
  }
}

class _SetLine extends StatelessWidget {
  const _SetLine({required this.exercise, required this.set});

  final WorkoutExerciseDetail exercise;
  final WorkoutSet set;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final data = exercise.exercise;

    final (icon, color) = switch (set.status) {
      SetStatus.completed => (Icons.check_circle, scheme.primary),
      SetStatus.skipped => (
        Icons.remove_circle_outline,
        scheme.onSurfaceVariant,
      ),
      SetStatus.pending => (
        Icons.radio_button_unchecked,
        scheme.onSurfaceVariant,
      ),
    };
    final text = switch (set.status) {
      SetStatus.completed => describeSetResult(
        measurementType: data.measurementType,
        weightKg: set.actualWeightKg,
        reps: set.actualReps,
        durationSeconds: set.actualDurationSeconds,
        weightMode: data.weightMode,
      ),
      SetStatus.skipped => 'Omitida',
      SetStatus.pending => 'Pendiente',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text('Serie ${set.setNumber}'),
          const Spacer(),
          Text(
            text,
            style: TextStyle(
              color: set.status == SetStatus.completed ? null : color,
            ),
          ),
        ],
      ),
    );
  }
}
