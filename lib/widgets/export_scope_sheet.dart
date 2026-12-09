import 'package:gym_app/repositories/backup_service.dart';
import 'package:material_ui/material_ui.dart';

/// Pregunta qué exportar. Devuelve null si se cierra sin elegir.
Future<BackupScope?> pickExportScope(BuildContext context) {
  return showModalBottomSheet<BackupScope>(
    context: context,
    showDragHandle: true,
    builder: (_) => const _ExportScopeSheet(),
  );
}

class _ExportScopeSheet extends StatelessWidget {
  const _ExportScopeSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              '¿Qué querés exportar?',
              style: theme.textTheme.titleMedium,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title: const Text('Todo'),
            subtitle: const Text('Rutinas y entrenamientos (copia completa)'),
            onTap: () => Navigator.of(context).pop(BackupScope.all),
          ),
          ListTile(
            leading: const Icon(Icons.list_alt_outlined),
            title: const Text('Solo rutinas'),
            subtitle: const Text('Las rutinas con sus ejercicios'),
            onTap: () => Navigator.of(context).pop(BackupScope.routines),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Solo entrenamientos'),
            subtitle: const Text('El historial con todas sus series'),
            onTap: () => Navigator.of(context).pop(BackupScope.workouts),
          ),
        ],
      ),
    );
  }
}
