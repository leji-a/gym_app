import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/date_format.dart';
import 'package:gym_app/core/progress_calculator.dart';
import 'package:gym_app/core/set_format.dart';
import 'package:gym_app/models/exercise_progress.dart';
import 'package:gym_app/providers/progress_provider.dart';
import 'package:gym_app/screens/workout_launcher.dart';
import 'package:gym_app/widgets/placeholder_view.dart';
import 'package:gym_app/widgets/progress_line_chart.dart';
import 'package:material_ui/material_ui.dart';

/// Gráfico y sesiones de un ejercicio.
class ExerciseProgressScreen extends ConsumerStatefulWidget {
  const ExerciseProgressScreen({super.key, required this.historyKey});

  /// Clave normalizada del ejercicio (`ExerciseHistory.key`).
  final String historyKey;

  @override
  ConsumerState<ExerciseProgressScreen> createState() =>
      _ExerciseProgressScreenState();
}

class _ExerciseProgressScreenState
    extends ConsumerState<ExerciseProgressScreen> {
  ProgressVariant? _variant;
  ProgressMetric? _metric;

  /// Punto elegido en el gráfico; null significa "el último".
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final histories = ref.watch(exerciseHistoriesProvider);
    final all = histories.value;
    final history = all?.where((h) => h.key == widget.historyKey).firstOrNull;

    final Widget body;
    if (history != null) {
      body = _buildBody(history);
    } else if (all != null) {
      body = const PlaceholderView(
        icon: Icons.show_chart,
        title: 'No hay datos para este ejercicio',
        message: 'No hay series realizadas de este ejercicio.',
      );
    } else if (histories.hasError) {
      body = PlaceholderView(
        icon: Icons.error_outline,
        title: 'No se pudo calcular el progreso',
        message: '${histories.error}',
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(title: Text(history?.name ?? 'Progreso')),
      body: body,
    );
  }

  Widget _buildBody(ExerciseHistory history) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final variants = history.variants;
    final variantHistory = variants.firstWhere(
      (v) => v.variant == _variant,
      orElse: () => variants.first,
    );
    final metrics = availableMetrics(variantHistory);
    final metric = metrics.contains(_metric)
        ? _metric!
        : (metrics.isEmpty ? null : metrics.first);
    final points = metric == null
        ? const <ProgressPoint>[]
        : seriesFor(variantHistory, metric);
    final selected = _selectedIndex != null && _selectedIndex! < points.length
        ? _selectedIndex!
        : points.length - 1;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (variants.length > 1) ...[
          Text('Forma de medirlo', style: theme.textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(
            'Este ejercicio se registró de más de una forma. No se mezclan: '
            'elegí cuál ver.',
            style: muted,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final item in variants)
                ChoiceChip(
                  label: Text(item.variant.label),
                  selected: item.variant == variantHistory.variant,
                  onSelected: (_) => setState(() {
                    _variant = item.variant;
                    _metric = null;
                    _selectedIndex = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (metric == null)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Todavía no hay datos para graficar. Completá series con '
                'peso, repeticiones o duración.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          )
        else ...[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final item in metrics)
                ChoiceChip(
                  label: Text(item.label),
                  selected: item == metric,
                  onSelected: (_) => setState(() {
                    _metric = item;
                    _selectedIndex = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(metric.description, style: muted),
          const SizedBox(height: 12),
          _StatsRow(points: points, metric: metric),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${points[selected].sequenceNumber} · '
                    '${formatShortDate(points[selected].date)} · '
                    '${formatMetricValue(points[selected].value, metric.unit)}',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  ProgressLineChart(
                    points: points,
                    selectedIndex: selected,
                    onSelected: (index) =>
                        setState(() => _selectedIndex = index),
                    semanticsLabel:
                        'Gráfico de ${metric.label} en ${points.length} '
                        'sesiones',
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        Text(
          'Sesiones (${variantHistory.sessions.length})',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        for (final session in variantHistory.sessions.reversed)
          _SessionTile(
            session: session,
            variant: variantHistory.variant,
            metric: metric,
          ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.points, required this.metric});

  final List<ProgressPoint> points;
  final ProgressMetric metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final first = points.first;
    final last = points.last;
    final best = bestPoint(points);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Stat(label: 'Primera', point: first, metric: metric),
            ),
            Expanded(
              child: _Stat(label: 'Mejor', point: best, metric: metric),
            ),
            Expanded(
              child: _Stat(label: 'Última', point: last, metric: metric),
            ),
          ],
        ),
        if (points.length > 1) ...[
          const SizedBox(height: 8),
          Text(
            'Cambio desde la primera sesión: '
            '${formatMetricChange(first.value, last.value, metric.unit)}',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.point, required this.metric});

  final String label;
  final ProgressPoint point;
  final ProgressMetric metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          formatMetricValue(point.value, metric.unit),
          style: theme.textTheme.titleMedium,
        ),
        Text(formatShortDate(point.date), style: muted),
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.session,
    required this.variant,
    required this.metric,
  });

  final ExerciseSession session;
  final ProgressVariant variant;
  final ProgressMetric? metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final value = metric == null ? null : metricValue(metric!, session.sets);
    final sets = [
      for (final set in session.sets)
        describeSetResult(
          measurementType: variant.measurementType,
          weightKg: set.weightKg,
          reps: set.reps,
          durationSeconds: set.durationSeconds,
          weightMode: variant.weightMode,
        ),
    ].join('  ·  ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openWorkoutDetail(context, session.workoutId),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${session.sequenceNumber} · '
                      '${formatWeekdayShortDate(session.date)}',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(sets, style: muted),
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 12),
                Text(
                  formatMetricValue(value, metric!.unit),
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
