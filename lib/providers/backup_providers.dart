import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/providers/database_provider.dart';
import 'package:gym_app/repositories/backup_file_gateway.dart';
import 'package:gym_app/repositories/backup_service.dart';
import 'package:gym_app/repositories/file_picker_backup_gateway.dart';

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(databaseProvider)),
);

final backupFileGatewayProvider = Provider<BackupFileGateway>(
  (ref) => const FilePickerBackupGateway(),
);
