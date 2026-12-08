import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/providers/routine_providers.dart';
import 'package:gym_app/providers/routines_ui_provider.dart';
import 'package:gym_app/widgets/add_item_field.dart';
import 'package:gym_app/widgets/placeholder_view.dart';
import 'package:gym_app/widgets/routine_card.dart';
import 'package:gym_app/widgets/run_guarded.dart';
import 'package:material_ui/material_ui.dart';

/// Lista de rutinas guardadas. Solo una puede estar desplegada a la vez.
class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Rutinas')),
      body: routines.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => PlaceholderView(
          icon: Icons.error_outline,
          title: 'No se pudieron cargar las rutinas',
          message: '$error',
        ),
        data: (items) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AddItemField(
              hint: 'Nueva rutina',
              tooltip: 'Crear rutina',
              onAdd: (name) {
                return runGuarded(context, () async {
                  final id = await ref
                      .read(routinesProvider.notifier)
                      .createRoutine(name);
                  // La rutina nueva se abre directo en modo edición.
                  ref
                      .read(routinesUiProvider.notifier)
                      .expand(id, editing: true);
                });
              },
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              const PlaceholderView(
                icon: Icons.fitness_center,
                title: 'Todavía no hay rutinas',
                message:
                    'Escribí un nombre arriba y tocá + para crear la '
                    'primera.',
              )
            else
              for (final item in items)
                RoutineCard(key: ValueKey(item.id), item: item),
          ],
        ),
      ),
    );
  }
}
