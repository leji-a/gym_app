import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/date_format.dart';
import 'package:gym_app/providers/backup_providers.dart';
import 'package:gym_app/providers/progress_provider.dart';
import 'package:gym_app/providers/routine_providers.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/repositories/backup_service.dart';
import 'package:gym_app/widgets/confirm_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gym_app/providers/routines_ui_provider.dart';

/// Texto de confirmación antes de reemplazar los datos.
String describeImport({
  required BackupSummary current,
  required BackupSummary incoming,
}) {
  String workouts(int count) {
    return count == 1 ? '1 entrenamiento' : '$count entrenamientos';
  }

  final date = incoming.exportedAt;
  final from = date == null ? '' : ', exportada el ${formatShortDate(date)}';
  return 'Se van a reemplazar TODOS tus datos actuales '
      '(${workouts(current.workouts)}) por los del archivo '
      '(${workouts(incoming.workouts)}$from).\n\n'
      'Esta acción no se puede deshacer. Si no tenés una copia de lo actual, '
      'cancelá y exportala primero.';
}

/// Guarda todos los datos en un archivo elegido por la persona.
Future<void> exportData(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);

  try {
    final json = await ref.read(backupServiceProvider).export();
    final saved = await ref
        .read(backupFileGatewayProvider)
        .save(
          fileName: backupFileName(DateTime.now()),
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

/// Reemplaza todos los datos por los de un archivo elegido, con confirmación.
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
  final confirmed = await showConfirmDialog(
    context,
    title: 'Importar datos',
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
  say('Datos importados.');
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
