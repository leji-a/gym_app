import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/providers/routine_providers.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/screens/active_workout_screen.dart';
import 'package:gym_app/screens/workout_detail_screen.dart';
import 'package:gym_app/widgets/run_guarded.dart';
import 'package:material_ui/material_ui.dart';

/// Abre la pantalla de entrenamiento (para continuar o editar una sesión).
Future<void> openWorkout(BuildContext context, int workoutId) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ActiveWorkoutScreen(workoutId: workoutId),
    ),
  );
}

/// Abre el detalle (solo lectura) de una sesión del historial.
Future<void> openWorkoutDetail(BuildContext context, int workoutId) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => WorkoutDetailScreen(workoutId: workoutId),
    ),
  );
}

/// Crea un entrenamiento a partir de una rutina y abre su pantalla.
Future<void> startWorkout(
  BuildContext context,
  WidgetRef ref,
  int routineId,
) async {
  int? workoutId;
  await runGuarded(context, () async {
    final workout = await ref
        .read(workoutRepositoryProvider)
        .startFromRoutine(routineId);
    workoutId = workout.id;
  });

  final id = workoutId;
  // Si hubo un error, ya se avisó; si la pantalla se cerró, no se navega.
  if (id == null || !context.mounted) return;

  // SQLite puede reutilizar el id de una sesión eliminada: se descarta
  // cualquier estado viejo guardado en memoria con ese id.
  ref.invalidate(workoutProvider(id));
  ref.invalidate(workoutSummariesProvider);
  await openWorkout(context, id);
}

/// Muestra las rutinas para elegir una e iniciar el entrenamiento.
Future<void> pickRoutineAndStart(BuildContext context, WidgetRef ref) async {
  final routineId = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (_) => const RoutinePickerSheet(),
  );
  if (routineId == null || !context.mounted) return;

  await startWorkout(context, ref, routineId);
}

/// Hoja inferior con la lista de rutinas. Devuelve el id de la elegida.
class RoutinePickerSheet extends ConsumerWidget {
  const RoutinePickerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Elegí una rutina', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            routines.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) =>
                  Text('No se pudieron cargar las rutinas: $error'),
              data: (items) {
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Todavía no tenés rutinas. Creá una en la pestaña '
                      'Rutinas.',
                    ),
                  );
                }
                return Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final item in items)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.routine.name),
                          subtitle: Text(
                            item.exercises.isEmpty
                                ? 'Sin ejercicios'
                                : (item.exercises.length == 1
                                      ? '1 ejercicio'
                                      : '${item.exercises.length} ejercicios'),
                          ),
                          trailing: const Icon(Icons.play_arrow),
                          enabled: item.exercises.isNotEmpty,
                          onTap: () => Navigator.of(context).pop(item.id),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
