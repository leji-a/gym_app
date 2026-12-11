import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/exercise_format.dart';
import 'package:gym_app/core/haptics.dart';
import 'package:gym_app/models/routine_exercise.dart';
import 'package:gym_app/models/routine_with_exercises.dart';
import 'package:gym_app/providers/exercise_settings_provider.dart';
import 'package:gym_app/providers/routine_providers.dart';
import 'package:gym_app/providers/routines_ui_provider.dart';
import 'package:gym_app/screens/workout_launcher.dart';
import 'package:gym_app/widgets/add_item_field.dart';
import 'package:gym_app/widgets/confirm_dialog.dart';
import 'package:gym_app/widgets/routine_exercise_editor.dart';
import 'package:gym_app/widgets/run_guarded.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta de una rutina: un encabezado que se toca para desplegarla y, al
/// desplegarse, su contenido (lectura o edición en el mismo lugar).
class RoutineCard extends ConsumerWidget {
  const RoutineCard({super.key, required this.item});

  final RoutineWithExercises item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = ref.watch(routinesUiProvider);
    final expanded = ui.isExpanded(item.id);
    final editing = ui.isEditing(item.id);
    final count = item.exercises.length;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            title: Text(
              item.routine.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Text(count == 1 ? '1 ejercicio' : '$count ejercicios'),
            trailing: AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.expand_more),
            ),
            onTap: () => ref.read(routinesUiProvider.notifier).toggle(item.id),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: editing
                        ? _EditBody(item: item)
                        : _ReadBody(item: item),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Contenido desplegado en modo lectura.
class _ReadBody extends ConsumerWidget {
  const _ReadBody({required this.item});

  final RoutineWithExercises item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.exercises.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Esta rutina todavía no tiene ejercicios. '
              'Tocá "Editar" para agregarlos.',
              style: textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final exercise in item.exercises)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exercise.name, style: textTheme.titleSmall),
                  Text(
                    _summary(exercise),
                    style: textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (exercise.notes != null && exercise.notes!.isNotEmpty)
                    Text(
                      exercise.notes!,
                      style: textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () {
                ref.read(routinesUiProvider.notifier).startEditing(item.id);
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar'),
            ),
            FilledButton.icon(
              onPressed: item.exercises.isEmpty
                  ? null
                  : () => startWorkout(context, ref, item.id),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Usar rutina'),
            ),
          ],
        ),
      ],
    );
  }

  String _summary(RoutineExercise exercise) {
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
}

/// Contenido desplegado en modo edición. Todo se guarda automáticamente.
class _EditBody extends ConsumerStatefulWidget {
  const _EditBody({required this.item});

  final RoutineWithExercises item;

  @override
  ConsumerState<_EditBody> createState() => _EditBodyState();
}

class _EditBodyState extends ConsumerState<_EditBody> {
  late final TextEditingController _nameController;
  late final FocusNode _nameFocus;
  bool _nameEmpty = false;

  /// Ids de los ejercicios que están desplegados. Es solo estado de pantalla:
  /// al entrar en edición todos arrancan contraídos.
  final Set<int> _expandedIds = {};

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item.routine.name);
    _nameFocus = FocusNode()..addListener(_onNameFocusChange);
  }

  @override
  void didUpdateWidget(_EditBody oldWidget) {
    super.didUpdateWidget(oldWidget);

    final oldIds = {for (final e in oldWidget.item.exercises) e.id};
    final currentIds = {for (final e in widget.item.exercises) e.id!};

    // Un ejercicio recién agregado aparece desplegado para configurarlo.
    for (final exercise in widget.item.exercises) {
      if (!oldIds.contains(exercise.id)) _expandedIds.add(exercise.id!);
    }
    // Se olvidan los ejercicios que ya no existen.
    _expandedIds.retainAll(currentIds);
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _nameController.dispose();
    super.dispose();
  }

  bool get _allExpanded =>
      widget.item.exercises.isNotEmpty &&
      widget.item.exercises.every((e) => _expandedIds.contains(e.id));

  void _toggleExercise(int id) {
    setState(() {
      if (!_expandedIds.remove(id)) _expandedIds.add(id);
    });
  }

  void _toggleAll() {
    setState(() {
      if (_allExpanded) {
        _expandedIds.clear();
      } else {
        _expandedIds.addAll(widget.item.exercises.map((e) => e.id!));
      }
    });
  }

  void _onNameFocusChange() {
    if (!_nameFocus.hasFocus && _nameController.text.trim().isEmpty) {
      setState(() {
        _nameController.text = widget.item.routine.name;
        _nameEmpty = false;
      });
    }
  }

  void _onNameChanged(String text) {
    final empty = text.trim().isEmpty;
    setState(() => _nameEmpty = empty);
    if (empty) return;

    runGuarded(
      context,
      () => ref
          .read(routinesProvider.notifier)
          .renameRoutine(widget.item.id, text),
    );
  }

  Future<void> _confirmDeleteExercise(RoutineExercise exercise) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Eliminar ejercicio',
      message: '¿Eliminar "${exercise.name}" de esta rutina?',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed || !mounted) return;

    await runGuarded(
      context,
      () => ref
          .read(routinesProvider.notifier)
          .deleteExercise(widget.item.id, exercise.id!),
    );
  }

  Future<void> _confirmDeleteRoutine() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Eliminar rutina',
      message:
          'Se eliminarán la rutina y sus ejercicios. '
          'Los entrenamientos ya realizados se conservan.',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed || !mounted) return;

    ref.read(routinesUiProvider.notifier).collapse();
    await runGuarded(
      context,
      () => ref.read(routinesProvider.notifier).deleteRoutine(widget.item.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    final notifier = ref.read(routinesProvider.notifier);
    final settings = ref.watch(exerciseSettingsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nameController,
          focusNode: _nameFocus,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Nombre de la rutina',
            isDense: true,
            border: const OutlineInputBorder(),
            errorText: _nameEmpty ? 'El nombre no puede estar vacío' : null,
          ),
          onChanged: _onNameChanged,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text('Ejercicios', style: theme.textTheme.titleSmall),
            ),
            if (item.exercises.length > 1)
              TextButton.icon(
                onPressed: _toggleAll,
                icon: Icon(
                  _allExpanded ? Icons.unfold_less : Icons.unfold_more,
                ),
                label: Text(_allExpanded ? 'Contraer todos' : 'Expandir todos'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (item.exercises.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Escribí el nombre de un ejercicio y tocá + para agregarlo.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderStart: (_) => AppHaptics.dragStart(),
          onReorderItem: (oldIndex, newIndex) {
            runGuarded(
              context,
              () => notifier.moveExercise(item.id, oldIndex, newIndex),
            );
          },
          children: [
            for (var i = 0; i < item.exercises.length; i++)
              RoutineExerciseEditor(
                key: ValueKey(item.exercises[i].id),
                exercise: item.exercises[i],
                index: i,
                expanded: _expandedIds.contains(item.exercises[i].id),
                onToggleExpanded: () => _toggleExercise(item.exercises[i].id!),
                onChanged: (updated) {
                  runGuarded(context, () => notifier.updateExercise(updated));
                },
                onDelete: () => _confirmDeleteExercise(item.exercises[i]),
                settings: settings,
              ),
          ],
        ),
        const SizedBox(height: 8),
        AddItemField(
          hint: 'Nuevo ejercicio',
          tooltip: 'Agregar ejercicio',
          onAdd: (name) {
            return runGuarded(context, () async {
              await notifier.addExercise(item.id, name);
            });
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            TextButton.icon(
              onPressed: _confirmDeleteRoutine,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Eliminar rutina'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
            ),
            const Spacer(),
            FilledButton(
              onPressed: () {
                ref.read(routinesUiProvider.notifier).stopEditing();
              },
              child: const Text('Listo'),
            ),
          ],
        ),
      ],
    );
  }
}
