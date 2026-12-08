import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/date_format.dart';
import 'package:gym_app/core/search_key.dart';
import 'package:gym_app/models/exercise_progress.dart';
import 'package:gym_app/providers/progress_provider.dart';
import 'package:gym_app/screens/exercise_progress_screen.dart';
import 'package:gym_app/widgets/placeholder_view.dart';
import 'package:material_ui/material_ui.dart';

/// Progreso: lista de ejercicios con su historial; cada uno abre su gráfico.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final histories = ref.watch(exerciseHistoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progreso'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(exerciseHistoriesProvider.notifier).refresh(),
          ),
        ],
      ),
      body: histories.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => PlaceholderView(
          icon: Icons.error_outline,
          title: 'No se pudo calcular el progreso',
          message: '$error',
        ),
        data: _buildBody,
      ),
    );
  }

  Widget _buildBody(List<ExerciseHistory> all) {
    if (all.isEmpty) {
      return const PlaceholderView(
        icon: Icons.show_chart,
        title: 'Todavía no hay progreso para mostrar',
        message:
            'Los gráficos se arman con las series que marcás como hechas en '
            'tus entrenamientos.',
      );
    }

    final query = searchKey(_query);
    final visible = query.isEmpty
        ? all
        : [
            for (final h in all)
              if (searchKey(h.name).contains(query)) h,
          ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Buscar ejercicio',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? const PlaceholderView(
                  icon: Icons.search_off,
                  title: 'Sin resultados',
                  message: 'Ningún ejercicio coincide con la búsqueda.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final history = visible[index];
                    return _ExerciseTile(history: history);
                  },
                ),
        ),
      ],
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({required this.history});

  final ExerciseHistory history;

  @override
  Widget build(BuildContext context) {
    final count = history.sessionCount;
    final sessions = count == 1 ? '1 sesión' : '$count sesiones';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(history.name),
        subtitle: Text(
          '$sessions · última: ${formatShortDate(history.lastDate)}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ExerciseProgressScreen(historyKey: history.key),
            ),
          );
        },
      ),
    );
  }
}
