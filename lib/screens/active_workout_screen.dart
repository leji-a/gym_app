import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/haptics.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/models/workout_set.dart';
import 'package:gym_app/providers/exercise_settings_provider.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/widgets/add_item_field.dart';
import 'package:gym_app/widgets/placeholder_view.dart';
import 'package:gym_app/widgets/run_guarded.dart';
import 'package:gym_app/widgets/workout_exercise_card.dart';
import 'package:material_ui/material_ui.dart';

/// Pantalla de un entrenamiento en curso. Todo se guarda al instante: no hay
/// botón de guardar ni de finalizar.
class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({super.key, required this.workoutId});

  final int workoutId;

  @override
  ConsumerState<ActiveWorkoutScreen> createState() =>
      _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  /// Ejercicio desplegado (solo uno a la vez).
  int? _expandedExerciseId;
  bool _expansionInitialized = false;

  /// Última serie que el usuario tildó u omitió. La "siguiente" serie se
  /// busca a partir de ella.
  int? _anchorSetId;

  WorkoutNotifier get _notifier {
    return ref.read(workoutProvider(widget.workoutId).notifier);
  }

  void _run(Future<void> Function() action) {
    runGuarded(context, action);
  }

  PendingSet? _currentSet(WorkoutDetail detail) {
    final anchor = _anchorSetId;
    return anchor == null
        ? detail.nextPending
        : detail.nextPendingAfter(anchor);
  }

  void _toggleExercise(int exerciseId) {
    setState(() {
      _expandedExerciseId = _expandedExerciseId == exerciseId
          ? null
          : exerciseId;
    });
  }

  void _toggleDone(WorkoutSet set) {
    final id = set.id!;
    if (set.status == SetStatus.completed) {
      setState(() => _anchorSetId = null);
      _run(() => _notifier.setSetStatus(id, SetStatus.pending));
    } else {
      AppHaptics.selection();
      setState(() => _anchorSetId = id);
      _run(() => _notifier.setSetStatus(id, SetStatus.completed));
    }
  }

  void _skipSet(WorkoutSet set) {
    final id = set.id!;
    setState(() => _anchorSetId = id);
    _run(() => _notifier.setSetStatus(id, SetStatus.skipped));
  }

  void _reopenSet(WorkoutSet set) {
    final id = set.id!;
    setState(() => _anchorSetId = null);
    _run(() => _notifier.setSetStatus(id, SetStatus.pending));
  }

  Future<void> _addExercise(String name) {
    return runGuarded(context, () async {
      final id = await _notifier.addExercise(name);
      if (!mounted) return;
      // El ejercicio nuevo aparece desplegado para cargar sus valores.
      setState(() => _expandedExerciseId = id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final workout = ref.watch(workoutProvider(widget.workoutId));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          workout.value?.workout.routineNameSnapshot ?? 'Entrenamiento',
        ),
      ),
      body: workout.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => PlaceholderView(
          icon: Icons.error_outline,
          title: 'No se pudo abrir el entrenamiento',
          message: '$error',
        ),
        data: _buildContent,
      ),
    );
  }

  Widget _buildContent(WorkoutDetail detail) {
    // Al abrir, se despliega el ejercicio con la próxima serie pendiente.
    if (!_expansionInitialized) {
      _expansionInitialized = true;
      _expandedExerciseId = detail.nextPending?.exercise.id;
    }
    final currentSetId = _currentSet(detail)?.set.id;
    final settings = ref.watch(exerciseSettingsProvider);

    return ReorderableListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      buildDefaultDragHandles: false,
      header: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _WorkoutSummaryCard(detail: detail),
      ),
      footer: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: AddItemField(
          hint: 'Nuevo ejercicio',
          tooltip: 'Agregar ejercicio',
          onAdd: _addExercise,
        ),
      ),
      onReorderStart: (_) => AppHaptics.dragStart(),
      onReorderItem: (oldIndex, newIndex) {
        _run(() => _notifier.moveExercise(oldIndex, newIndex));
      },
      children: [
        for (var i = 0; i < detail.exercises.length; i++)
          WorkoutExerciseCard(
            key: ValueKey(detail.exercises[i].id),
            detail: detail.exercises[i],
            index: i,
            expanded: _expandedExerciseId == detail.exercises[i].id,
            currentSetId: currentSetId,
            onToggle: () => _toggleExercise(detail.exercises[i].id),
            onSetChanged: (set) => _run(() => _notifier.updateSet(set)),
            onSetToggleDone: _toggleDone,
            onSetSkip: _skipSet,
            onSetReopen: _reopenSet,
            onSetDelete: (set) => _run(() => _notifier.removeSet(set.id!)),
            onAddSet: () {
              _run(() => _notifier.addSet(detail.exercises[i].id));
            },
            onSkipExercise: () {
              _run(() => _notifier.skipExercise(detail.exercises[i].id));
            },
            onReopenExercise: () {
              _run(() => _notifier.reopenExercise(detail.exercises[i].id));
            },
            settings: settings,
          ),
      ],
    );
  }
}

/// Estado general de la sesión: en curso o completa, con su progreso.
class _WorkoutSummaryCard extends StatelessWidget {
  const _WorkoutSummaryCard({required this.detail});

  final WorkoutDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = detail.totalSets;
    final done = detail.completedSets;
    final skipped = detail.skippedSets;
    final complete = detail.isComplete;
    final allSkipped = total > 0 && detail.pendingSets == 0 && done == 0;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    final skippedText = skipped == 0
        ? ''
        : (skipped == 1 ? ' · 1 omitida' : ' · $skipped omitidas');

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  complete ? Icons.check_circle : Icons.timelapse,
                  color: complete ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    complete ? 'Entrenamiento completo' : 'En curso',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Entrenamiento #${detail.workout.sequenceNumber} · '
              '$done de $total series realizadas$skippedText',
              style: muted,
            ),
            if (allSkipped)
              Text(
                'Todo quedó omitido: la sesión sigue incompleta.',
                style: muted,
              ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: total == 0 ? 0 : (done + skipped) / total,
            ),
          ],
        ),
      ),
    );
  }
}
