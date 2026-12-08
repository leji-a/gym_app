import 'package:gym_app/core/calendar_grid.dart';
import 'package:gym_app/core/date_format.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:material_ui/material_ui.dart';

/// Calendario mensual que marca los días con entrenamientos: punto lleno si
/// hay una sesión completa, anillo si hay una incompleta (o ambos).
class HistoryCalendar extends StatelessWidget {
  const HistoryCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.sessionsByDay,
    required this.selectedDay,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onToday,
    required this.onDayTap,
  });

  /// Mes que se muestra (se usa el año y el mes).
  final DateTime month;
  final DateTime today;

  /// Entrenamientos agrupados por día (ver `groupByDay`).
  final Map<DateTime, List<WorkoutSummary>> sessionsByDay;
  final DateTime? selectedDay;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onToday;

  /// Se llama al tocar un día que tiene entrenamientos.
  final ValueChanged<DateTime> onDayTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final cells = monthCells(month);
    final weeks = [
      for (var i = 0; i < cells.length; i += 7) cells.sublist(i, i + 7),
    ];

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Mes anterior',
              icon: const Icon(Icons.chevron_left),
              onPressed: onPreviousMonth,
            ),
            Expanded(
              child: Text(
                formatMonthYear(month),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Ir a hoy',
              icon: const Icon(Icons.today),
              onPressed: onToday,
            ),
            IconButton(
              tooltip: 'Mes siguiente',
              icon: const Icon(Icons.chevron_right),
              onPressed: onNextMonth,
            ),
          ],
        ),
        Row(
          children: [
            for (final initial in weekdayInitials)
              Expanded(
                child: Center(child: Text(initial, style: muted)),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (final week in weeks)
          Row(
            children: [
              for (final day in week)
                Expanded(
                  child: _DayCell(
                    day: day,
                    sessions: day == null
                        ? const []
                        : (sessionsByDay[day] ?? const []),
                    isToday: day != null && isSameDay(day, today),
                    isSelected:
                        day != null &&
                        selectedDay != null &&
                        isSameDay(day, selectedDay!),
                    onTap: day == null || !sessionsByDay.containsKey(day)
                        ? null
                        : () => onDayTap(day),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 8),
        const _Legend(),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.sessions,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime? day;
  final List<WorkoutSummary> sessions;
  final bool isToday;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final date = day;
    if (date == null) return const SizedBox(height: 52);

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasComplete = sessions.any((s) => s.isComplete);
    final hasIncomplete = sessions.any((s) => !s.isComplete);

    return SizedBox(
      height: 52,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: isSelected ? scheme.primaryContainer : Colors.transparent,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isToday
                ? BorderSide(color: scheme.primary, width: 1.5)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: sessions.isEmpty
                        ? FontWeight.normal
                        : FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 8,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (hasComplete)
                        const _Marker(
                          key: ValueKey('mark-complete'),
                          complete: true,
                        ),
                      if (hasComplete && hasIncomplete)
                        const SizedBox(width: 4),
                      if (hasIncomplete)
                        const _Marker(
                          key: ValueKey('mark-incomplete'),
                          complete: false,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Punto lleno (completa) o anillo (incompleta).
class _Marker extends StatelessWidget {
  const _Marker({super.key, required this.complete});

  final bool complete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = complete ? scheme.primary : scheme.tertiary;

    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: complete ? color : null,
        border: complete ? null : Border.all(color: color, width: 1.5),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const _Marker(complete: true),
        const SizedBox(width: 6),
        Text('Sesión completa', style: style),
        const SizedBox(width: 20),
        const _Marker(complete: false),
        const SizedBox(width: 6),
        Text('Sesión incompleta', style: style),
      ],
    );
  }
}
