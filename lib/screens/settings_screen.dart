import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/app_constants.dart';
import 'package:gym_app/core/app_info.dart';
import 'package:gym_app/providers/theme_provider.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/backup_actions.dart';
import 'package:gym_app/theme/theme_options.dart';
import 'package:material_ui/material_ui.dart';

/// Configuración: tema, datos guardados, copia de seguridad y datos de la
/// app.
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
                  ButtonSegment(value: mode, label: Text(_modeLabel(mode))),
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
          const _SectionHeader('Datos'),
          const _DataSummary(),
          const _SectionHeader('Copia de seguridad'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'El archivo incluye tus rutinas y entrenamientos. El tema y el '
              'color no se incluyen.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: const Text('Exportar datos'),
            subtitle: const Text('Guardar todos tus datos en un archivo'),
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

  static String _modeLabel(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.light => 'Claro',
      AppThemeMode.dark => 'Oscuro',
      AppThemeMode.amoled => 'AMOLED',
    };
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
