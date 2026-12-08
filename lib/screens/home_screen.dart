import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/app_constants.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/settings_screen.dart';
import 'package:gym_app/screens/workout_launcher.dart';
import 'package:material_ui/material_ui.dart';

/// Pantalla de inicio: empezar un entrenamiento o continuar uno incompleto.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomplete =
        ref.watch(incompleteWorkoutsProvider).value ?? const <WorkoutSummary>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text(appName),
        actions: [
          IconButton(
            tooltip: 'Configuración',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (incomplete.isNotEmpty) ...[
            _ContinueCard(
              summary: incomplete.first,
              others: incomplete.length - 1,
            ),
            const SizedBox(height: 16),
          ],
          FilledButton.icon(
            onPressed: () => pickRoutineAndStart(context, ref),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Iniciar entrenamiento'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ofrece retomar la sesión incompleta más reciente.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.summary, required this.others});

  final WorkoutSummary summary;

  /// Cuántas sesiones incompletas más hay, además de [summary].
  final int others;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final workout = summary.workout;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Continuar sesión incompleta',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Entrenamiento #${workout.sequenceNumber} · '
              '${workout.routineNameSnapshot}',
            ),
            Text(
              '${summary.completedSets} de ${summary.totalSets} series '
              'realizadas',
              style: muted,
            ),
            if (others > 0)
              Text(
                others == 1
                    ? 'Hay 1 sesión incompleta más.'
                    : 'Hay $others sesiones incompletas más.',
                style: muted,
              ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: () => openWorkout(context, workout.id!),
              child: const Text('Continuar'),
            ),
          ],
        ),
      ),
    );
  }
}
