import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/calendar_grid.dart';
import 'package:gym_app/core/date_format.dart';
import 'package:gym_app/core/workout_calendar.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/workout_launcher.dart';
import 'package:gym_app/widgets/history_calendar.dart';
import 'package:gym_app/widgets/placeholder_view.dart';
import 'package:gym_app/widgets/workout_history_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Historial: calendario mensual y lista cronológica de entrenamientos.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late DateTime _month;

  /// Día elegido en el calendario para filtrar la lista, o null (todos).
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _month = firstDayOfMonth(DateTime.now());
  }

  void _changeMonth(DateTime month) {
    setState(() {
      _month = month;
      // La selección de otro mes confundiría: se quita al cambiar de mes.
      _selectedDay = null;
    });
  }

  void _toggleDay(DateTime day) {
    setState(() {
      final selected = _selectedDay;
      _selectedDay = selected != null && isSameDay(selected, day) ? null : day;
    });
  }

  @override
  Widget build(BuildContext context) {
    final summaries = ref.watch(workoutSummariesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: summaries.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => PlaceholderView(
          icon: Icons.error_outline,
          title: 'No se pudo cargar el historial',
          message: '$error',
        ),
        data: _buildBody,
      ),
    );
  }

  Widget _buildBody(List<WorkoutSummary> all) {
    final theme = Theme.of(context);
    final byDay = groupByDay(all);
    // Si el día elegido se quedó sin entrenamientos (por ejemplo, se eliminó el
    // último), se vuelve a mostrar todo.
    final selected = byDay.containsKey(_selectedDay) ? _selectedDay : null;
    final visible = selected == null
        ? all
        : (byDay[selected] ?? const <WorkoutSummary>[]);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverToBoxAdapter(
            child: HistoryCalendar(
              month: _month,
              today: DateTime.now(),
              sessionsByDay: byDay,
              selectedDay: selected,
              onPreviousMonth: () => _changeMonth(addMonths(_month, -1)),
              onNextMonth: () => _changeMonth(addMonths(_month, 1)),
              onToday: () => _changeMonth(firstDayOfMonth(DateTime.now())),
              onDayTap: _toggleDay,
            ),
          ),
        ),
        if (all.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: PlaceholderView(
              icon: Icons.history,
              title: 'Todavía no hay entrenamientos',
              message: 'Cuando empieces uno desde Inicio, va a aparecer acá.',
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selected == null
                          ? 'Todos los entrenamientos (${all.length})'
                          : 'Entrenamientos del ${formatShortDate(selected)}',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  if (selected != null)
                    TextButton(
                      onPressed: () => setState(() => _selectedDay = null),
                      child: const Text('Mostrar todos'),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverList.builder(
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final summary = visible[index];
                return WorkoutHistoryTile(
                  summary: summary,
                  onTap: () => openWorkoutDetail(context, summary.workout.id!),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
