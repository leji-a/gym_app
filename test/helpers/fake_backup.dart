import 'package:gym_app/repositories/backup_file_gateway.dart';
import 'package:gym_app/repositories/backup_service.dart';

/// Servicio de copias con respuestas fijas, sin base de datos.
/// Servicio de copias con respuestas fijas, sin base de datos.
class FakeBackupService implements BackupService {
  String json = '{"copia":"de prueba"}';
  BackupSummary incoming = BackupSummary(
    rowCounts: const {'workouts': 5},
    exportedAt: DateTime(2026, 12, 1),
  );
  BackupSummary current = const BackupSummary(rowCounts: {'workouts': 2});
  Object? inspectError;
  String? restoredJson;
  BackupScope? exportedScope;

  @override
  Future<String> export({
    BackupScope scope = BackupScope.all,
    DateTime? now,
  }) async {
    exportedScope = scope;
    return json;
  }

  @override
  Future<BackupSummary> inspect(String json) async {
    final error = inspectError;
    if (error != null) throw error;
    return incoming;
  }

  @override
  Future<BackupSummary> currentSummary() async => current;

  @override
  Future<void> restore(String json) async {
    restoredJson = json;
  }
}

/// Selector de archivos falso: guarda lo que se le pide y devuelve lo que
/// se le indique.
class FakeBackupFileGateway implements BackupFileGateway {
  bool saveResult = true;
  String? savedFileName;
  List<int>? savedBytes;
  List<int>? pickResult;

  @override
  Future<bool> save({
    required String fileName,
    required List<int> bytes,
  }) async {
    savedFileName = fileName;
    savedBytes = bytes;
    return saveResult;
  }

  @override
  Future<List<int>?> pick() async => pickResult;
}
