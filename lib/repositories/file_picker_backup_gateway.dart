import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:gym_app/repositories/backup_file_gateway.dart';

/// Implementación real, con los selectores de archivos del sistema.
///
/// Es el único archivo de la app que usa el paquete `file_picker`.
class FilePickerBackupGateway implements BackupFileGateway {
  const FilePickerBackupGateway();

  @override
  Future<bool> save({
    required String fileName,
    required List<int> bytes,
  }) async {
    final saved = await FilePicker.saveFile(
      dialogTitle: 'Guardar copia de seguridad',
      fileName: fileName,
      bytes: Uint8List.fromList(bytes),
    );
    return saved != null;
  }

  @override
  Future<List<int>?> pick() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    return file.readAsBytes();
  }
}
