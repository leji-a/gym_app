import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/app_constants.dart';
import 'package:gym_app/core/app_info.dart';
import 'package:gym_app/core/number_format.dart';
import 'package:gym_app/models/exercise_settings.dart';
import 'package:gym_app/providers/exercise_settings_provider.dart';
import 'package:gym_app/providers/theme_provider.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/backup_actions.dart';
import 'package:gym_app/theme/theme_options.dart';
import 'package:gym_app/widgets/number_stepper.dart';
import 'package:material_ui/material_ui.dart';

/// Configuración: tema, valores de los ejercicios, datos guardados, copia de
/// seguridad y datos de la app.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeSettingsProvider);
    final notifier = ref.read(themeSettingsProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const _SectionHeader('Tema'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<AppThemeMode>(
              showSelectedIcon: false,
              segments: [
                for (final mode in AppThemeMode.values)
                  ButtonSegment(value: mode, label: Text(mode.label)),
              ],
              selected: {settings.mode},
              onSelectionChanged: (selection) =>
                  notifier.setMode(selection.first),
            ),
          ),
          const _SectionHeader('Color de acentuación'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final accent in AppAccent.values)
                  _AccentSwatch(
                    accent: accent,
                    selected: accent == settings.accent,
                    onTap: () => notifier.setAccent(accent),
                  ),
              ],
            ),
          ),
          const _ExerciseSettingsSection(),
          const _SectionHeader('Datos'),
          const _DataSummary(),
          const _SectionHeader('Copia de seguridad'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Podés exportar todo, solo las rutinas o solo los '
              'entrenamientos. Al importar, la app detecta qué trae el '
              'archivo y reemplaza solo eso. El tema, el color y los valores '
              'por defecto no se incluyen.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: const Text('Exportar datos'),
            subtitle: const Text('Guardar tus datos en un archivo'),
            onTap: () => exportData(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Importar datos'),
            subtitle: const Text('Reemplazar tus datos con los de un archivo'),
            onTap: () => importData(context, ref),
          ),
          const _SectionHeader('Acerca de'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text(appName),
            subtitle: Text('Versión $appVersion'),
          ),
          const ListTile(
            leading: Icon(Icons.cloud_off_outlined),
            title: Text('Funciona sin conexión'),
            subtitle: Text(
              'No usa internet ni cuentas. Todo se guarda solo en este '
              'teléfono.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Licencias de código abierto'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: appName,
              applicationVersion: appVersion,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

/// Círculo de color con su nombre; el elegido lleva una tilde.
class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AppAccent accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final seed = accent.seedColor;
    final onSeed = ThemeData.estimateBrightnessForColor(seed) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return Semantics(
      button: true,
      selected: selected,
      label: accent.label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: seed,
                  border: selected
                      ? Border.all(color: theme.colorScheme.onSurface, width: 3)
                      : null,
                ),
                child: selected ? Icon(Icons.check, color: onSeed) : null,
              ),
              const SizedBox(height: 4),
              Text(accent.label, style: theme.textTheme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Incrementos de los botones + y −, y valores iniciales de un ejercicio
/// nuevo.
class _ExerciseSettingsSection extends ConsumerWidget {
  const _ExerciseSettingsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(exerciseSettingsProvider);
    final notifier = ref.read(exerciseSettingsProvider.notifier);
    final theme = Theme.of(context);

    Widget caption(String text) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader('Botones + y −'),
        caption('Cuánto suma o resta cada toque.'),
        _StepSelector(
          key: const ValueKey('step-weight'),
          title: 'Peso',
          options: weightStepOptions,
          value: settings.weightStepKg,
          format: (value) => '${formatNumber(value)} kg',
          onSelected: (value) {
            notifier.update(settings.copyWith(weightStepKg: value));
          },
        ),
        _StepSelector(
          key: const ValueKey('step-reps'),
          title: 'Repeticiones',
          options: repsStepOptions,
          value: settings.repsStep,
          format: formatNumber,
          onSelected: (value) {
            notifier.update(settings.copyWith(repsStep: value));
          },
        ),
        _StepSelector(
          key: const ValueKey('step-duration'),
          title: 'Duración',
          options: durationStepOptions,
          value: settings.durationStepSeconds,
          format: (value) => '${formatNumber(value)} s',
          onSelected: (value) {
            notifier.update(settings.copyWith(durationStepSeconds: value));
          },
        ),
        _StepSelector(
          key: const ValueKey('step-sets'),
          title: 'Series',
          options: setsStepOptions,
          value: settings.setsStep,
          format: formatNumber,
          onSelected: (value) {
            notifier.update(settings.copyWith(setsStep: value));
          },
        ),
        const _SectionHeader('Ejercicio nuevo'),
        caption(
          'Con qué valores arranca un ejercicio que agregás. Los ejercicios '
          'que ya tenés no cambian.',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              NumberStepper(
                key: const ValueKey('default-sets'),
                label: 'Series',
                value: settings.defaultSets.toDouble(),
                step: settings.setsStep,
                min: 1,
                onChanged: (value) {
                  if (value == null) return;
                  notifier.update(
                    settings.copyWith(defaultSets: value.round()),
                  );
                },
              ),
              NumberStepper(
                key: const ValueKey('default-reps'),
                label: 'Repeticiones',
                value: settings.defaultReps.toDouble(),
                step: settings.repsStep,
                min: 1,
                onChanged: (value) {
                  if (value == null) return;
                  notifier.update(
                    settings.copyWith(defaultReps: value.round()),
                  );
                },
              ),
              NumberStepper(
                key: const ValueKey('default-duration'),
                label: 'Duración',
                unit: 's',
                value: settings.defaultDurationSeconds.toDouble(),
                step: settings.durationStepSeconds,
                min: 1,
                onChanged: (value) {
                  if (value == null) return;
                  notifier.update(
                    settings.copyWith(defaultDurationSeconds: value.round()),
                  );
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
          child: TextButton.icon(
            onPressed: notifier.reset,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Restablecer valores'),
          ),
        ),
      ],
    );
  }
}

/// Un incremento a elegir entre varias opciones.
class _StepSelector extends StatelessWidget {
  const _StepSelector({
    super.key,
    required this.title,
    required this.options,
    required this.value,
    required this.format,
    required this.onSelected,
  });

  final String title;
  final List<double> options;
  final double value;
  final String Function(double value) format;
  final ValueChanged<double> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in options)
                ChoiceChip(
                  label: Text(format(option)),
                  selected: option == value,
                  onSelected: (_) => onSelected(option),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cuántos entrenamientos y series realizadas hay guardados.
class _DataSummary extends ConsumerWidget {
  const _DataSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaries = ref.watch(workoutSummariesProvider);
    final list = summaries.value;

    final String workouts;
    final String sets;
    if (list != null) {
      workouts = '${list.length}';
      sets = '${list.fold<int>(0, (total, s) => total + s.completedSets)}';
    } else if (summaries.hasError) {
      workouts = '—';
      sets = '—';
    } else {
      workouts = '…';
      sets = '…';
    }

    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.fitness_center),
          title: const Text('Entrenamientos registrados'),
          trailing: Text(workouts),
        ),
        ListTile(
          leading: const Icon(Icons.checklist),
          title: const Text('Series realizadas'),
          trailing: Text(sets),
        ),
      ],
    );
  }
}
