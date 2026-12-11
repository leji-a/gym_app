import 'package:gym_app/core/exercise_format.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/exercise_settings.dart';
import 'package:gym_app/models/routine_exercise.dart';
import 'package:gym_app/widgets/number_stepper.dart';
import 'package:material_ui/material_ui.dart';

/// Editor de un ejercicio dentro de una rutina. Cada cambio se informa de
/// inmediato a través de [onChanged] (guardado automático).
///
/// Contraído muestra solo el nombre y un resumen, lo que facilita reordenar
/// listas largas. Si [expanded] es true muestra todos los campos.
///
/// Debe usarse dentro de un `ReorderableListView` con
/// `buildDefaultDragHandles: false`.
class RoutineExerciseEditor extends StatefulWidget {
  const RoutineExerciseEditor({
    super.key,
    required this.exercise,
    required this.index,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onChanged,
    required this.onDelete,
    this.settings = const ExerciseSettings(),
  });

  final RoutineExercise exercise;

  /// Posición del ejercicio en la lista (la necesita el asa de arrastre).
  final int index;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<RoutineExercise> onChanged;
  final VoidCallback onDelete;

  /// Incrementos y valores iniciales configurados.
  final ExerciseSettings settings;

  @override
  State<RoutineExerciseEditor> createState() => _RoutineExerciseEditorState();
}

class _RoutineExerciseEditorState extends State<RoutineExerciseEditor> {
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late final FocusNode _nameFocus;
  bool _nameEmpty = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.exercise.name);
    _notesController = TextEditingController(text: widget.exercise.notes ?? '');
    _nameFocus = FocusNode()..addListener(_onNameFocusChange);
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Si el nombre quedó vacío, vuelve al último nombre válido.
  void _restoreNameIfEmpty() {
    if (_nameController.text.trim().isEmpty) {
      _nameController.text = widget.exercise.name;
      _nameEmpty = false;
    }
  }

  void _onNameFocusChange() {
    if (!_nameFocus.hasFocus && _nameController.text.trim().isEmpty) {
      setState(_restoreNameIfEmpty);
    }
  }

  void _toggle() {
    // Al contraer, el campo del nombre desaparece: se deja un nombre válido.
    if (widget.expanded) {
      setState(_restoreNameIfEmpty);
    }
    widget.onToggleExpanded();
  }

  void _onNameChanged(String text) {
    final empty = text.trim().isEmpty;
    setState(() => _nameEmpty = empty);
    if (empty) return;

    widget.onChanged(widget.exercise.copyWith(name: text));
  }

  void _onNotesChanged(String text) {
    final trimmed = text.trim();
    widget.onChanged(
      widget.exercise.copyWith(notes: () => trimmed.isEmpty ? null : trimmed),
    );
  }

  void _setMeasurementType(MeasurementType type) {
    final exercise = widget.exercise;
    if (type == exercise.measurementType) return;

    if (type == MeasurementType.duration) {
      widget.onChanged(
        exercise.copyWith(
          measurementType: type,
          targetReps: () => null,
          targetDurationSeconds: () =>
              exercise.targetDurationSeconds ??
              widget.settings.defaultDurationSeconds,
        ),
      );
    } else {
      widget.onChanged(
        exercise.copyWith(
          measurementType: type,
          targetDurationSeconds: () => null,
          targetReps: () => exercise.targetReps ?? widget.settings.defaultReps,
        ),
      );
    }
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

  Widget _buildHeader(BuildContext context) {
    final exercise = widget.exercise;
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Row(
      children: [
        ReorderableDelayedDragStartListener(
          index: widget.index,
          child: const Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 12, 8),
            child: Icon(Icons.drag_handle),
          ),
        ),
        Expanded(
          child: widget.expanded
              ? TextField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Ejercicio',
                    isDense: true,
                    border: const OutlineInputBorder(),
                    errorText: _nameEmpty
                        ? 'El nombre no puede estar vacío'
                        : null,
                  ),
                  onChanged: _onNameChanged,
                )
              : InkWell(
                  onTap: _toggle,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exercise.name,
                          style: textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _summary(exercise),
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        IconButton(
          tooltip: widget.expanded
              ? 'Contraer ejercicio'
              : 'Expandir ejercicio',
          icon: AnimatedRotation(
            turns: widget.expanded ? 0.5 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Icon(Icons.expand_more),
          ),
          onPressed: _toggle,
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    final exercise = widget.exercise;
    final textTheme = Theme.of(context).textTheme;
    final isReps = exercise.measurementType == MeasurementType.reps;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        SegmentedButton<MeasurementType>(
          segments: [
            for (final type in MeasurementType.values)
              ButtonSegment<MeasurementType>(
                value: type,
                label: Text(type.label),
              ),
          ],
          selected: {exercise.measurementType},
          showSelectedIcon: false,
          onSelectionChanged: (selection) {
            _setMeasurementType(selection.first);
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            NumberStepper(
              key: const ValueKey('sets'),
              label: 'Series',
              value: exercise.targetSets.toDouble(),
              step: widget.settings.setsStep,
              min: 1,
              onChanged: (value) {
                if (value == null) return;
                widget.onChanged(
                  widget.exercise.copyWith(targetSets: value.round()),
                );
              },
            ),
            if (isReps)
              NumberStepper(
                key: const ValueKey('reps'),
                label: 'Reps',
                value: exercise.targetReps?.toDouble(),
                step: widget.settings.repsStep,
                min: 1,
                onChanged: (value) {
                  widget.onChanged(
                    widget.exercise.copyWith(targetReps: () => value?.round()),
                  );
                },
              )
            else
              NumberStepper(
                key: const ValueKey('duration'),
                label: 'Duración',
                unit: 's',
                value: exercise.targetDurationSeconds?.toDouble(),
                step: widget.settings.durationStepSeconds,
                min: 1,
                onChanged: (value) {
                  widget.onChanged(
                    widget.exercise.copyWith(
                      targetDurationSeconds: () => value?.round(),
                    ),
                  );
                },
              ),
            NumberStepper(
              key: const ValueKey('weight'),
              label: 'Peso',
              unit: 'kg',
              value: exercise.targetWeightKg,
              step: widget.settings.weightStepKg,
              allowDecimals: true,
              allowEmpty: true,
              onChanged: (value) {
                widget.onChanged(
                  widget.exercise.copyWith(targetWeightKg: () => value),
                );
              },
            ),
          ],
        ),
        if (exercise.targetWeightKg != null) ...[
          const SizedBox(height: 12),
          Text('Tipo de peso', style: textTheme.labelLarge),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final mode in WeightMode.values)
                ChoiceChip(
                  label: Text(mode.label),
                  selected: exercise.weightMode == mode,
                  onSelected: (_) {
                    widget.onChanged(
                      widget.exercise.copyWith(weightMode: mode),
                    );
                  },
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Text('Se aplica a', style: textTheme.labelLarge),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in SideMode.values)
              ChoiceChip(
                label: Text(mode.label),
                selected: exercise.sideMode == mode,
                onSelected: (_) {
                  widget.onChanged(widget.exercise.copyWith(sideMode: mode));
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notesController,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Indicaciones (opcional)',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onChanged: _onNotesChanged,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: widget.onDelete,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Eliminar ejercicio'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: widget.expanded
                    ? _buildBody(context)
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
