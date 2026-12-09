import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/date_format.dart';
import 'package:gym_app/providers/backup_providers.dart';
import 'package:gym_app/providers/progress_provider.dart';
import 'package:gym_app/providers/routine_providers.dart';
import 'package:gym_app/providers/routines_ui_provider.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/repositories/backup_service.dart';
import 'package:gym_app/widgets/confirm_dialog.dart';
import 'package:gym_app/widgets/export_scope_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Texto de confirmación antes de reemplazar datos. Cambia según lo que
/// trae el archivo: todo, solo rutinas o solo entrenamientos.
String describeImport({
  required BackupSummary current,
  required BackupSummary incoming,
}) {
  String count(int value, String one, String many) {
    return value == 1 ? '1 $one' : '$value $many';
  }

  String workouts(int value) => count(value, 'entrenamiento', 'entrenamientos');
  String routines(int value) => count(value, 'rutina', 'rutinas');

  final date = incoming.exportedAt;
  final from = date == null ? '' : ', exportada el ${formatShortDate(date)}';
  const warning =
      'Esta acción no se puede deshacer. Si no tenés una copia de lo actual, '
      'cancelá y exportala primero.';

  return switch (incoming.scope) {
    BackupScope.all =>
      'Se van a reemplazar TODOS tus datos actuales '
          '(${workouts(current.workouts)}) por los del archivo '
          '(${workouts(incoming.workouts)}$from).\n\n$warning',
    BackupScope.routines =>
      'Se van a reemplazar TODAS tus rutinas actuales '
          '(${routines(current.routines)}) por las del archivo '
          '(${routines(incoming.routines)}$from).\n\n'
          'Tus entrenamientos no se tocan: conservan sus datos, pero dejan '
          'de estar vinculados a una rutina.\n\n$warning',
    BackupScope.workouts =>
      'Se van a reemplazar TODOS tus entrenamientos actuales '
          '(${workouts(current.workouts)}) por los del archivo '
          '(${workouts(incoming.workouts)}$from).\n\n'
          'Tus rutinas no se tocan. Los entrenamientos importados no quedan '
          'vinculados a una rutina.\n\n$warning',
  };
}

/// Pregunta qué exportar y lo guarda en un archivo elegido por la persona.
Future<void> exportData(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);

  final scope = await pickExportScope(context);
  if (scope == null || !context.mounted) return;

  try {
    final json = await ref.read(backupServiceProvider).export(scope: scope);
    final saved = await ref
        .read(backupFileGatewayProvider)
        .save(
          fileName: backupFileName(DateTime.now(), scope: scope),
          bytes: utf8.encode(json),
        );
    if (saved) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Copia de seguridad guardada.')),
      );
    }
  } catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text('No se pudo exportar: $error')),
    );
  }
}

/// Reemplaza los datos que trae un archivo elegido, con confirmación. La app
/// detecta si el archivo trae todo, solo rutinas o solo entrenamientos.
Future<void> importData(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) {
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  final service = ref.read(backupServiceProvider);
  String? json;
  BackupSummary? incoming;
  BackupSummary? current;

  try {
    final bytes = await ref.read(backupFileGatewayProvider).pick();
    if (bytes == null) return;
    json = utf8.decode(bytes);
    incoming = await service.inspect(json);
    current = await service.currentSummary();
  } on FormatException {
    say('El archivo no se pudo leer como texto.');
    return;
  } on BackupException catch (error) {
    say(error.message);
    return;
  } catch (error) {
    say('No se pudo leer el archivo: $error');
    return;
  }

  if (!context.mounted) return;
  final scope = incoming.scope;
  final confirmed = await showConfirmDialog(
    context,
    title: switch (scope) {
      BackupScope.all => 'Importar datos',
      BackupScope.routines => 'Importar rutinas',
      BackupScope.workouts => 'Importar entrenamientos',
    },
    message: describeImport(current: current, incoming: incoming),
    confirmLabel: 'Reemplazar',
  );
  if (!confirmed || !context.mounted) return;

  try {
    await service.restore(json);
  } on BackupException catch (error) {
    say(error.message);
    return;
  } catch (error) {
    say('No se pudo importar: $error');
    return;
  }

  _refreshAllData(ref);
  say(switch (scope) {
    BackupScope.all => 'Datos importados.',
    BackupScope.routines => 'Rutinas importadas.',
    BackupScope.workouts => 'Entrenamientos importados.',
  });
}

/// Descarta lo que las pantallas tenían en memoria: ahora la base es otra.
void _refreshAllData(WidgetRef ref) {
  ref.read(progressCacheProvider).clear();
  ref.invalidate(exerciseHistoriesProvider);
  ref.invalidate(workoutProvider);
  ref.invalidate(workoutSummariesProvider);
  ref.invalidate(incompleteWorkoutsProvider);
  ref.invalidate(routinesProvider);
  ref.invalidate(routinesUiProvider);
}
