import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/providers/backup_providers.dart';
import 'package:gym_app/providers/theme_provider.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/repositories/backup_service.dart';
import 'package:gym_app/repositories/theme_settings_store.dart';
import 'package:gym_app/screens/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_backup.dart';
import '../helpers/fake_workout_repository.dart';

Future<void> pumpSettings(
  WidgetTester tester, {
  required FakeBackupService service,
  required FakeBackupFileGateway gateway,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repository = FakeWorkoutRepository(
    buildWorkout([
      buildExercise(1, 'Remo', [SetStatus.completed, SetStatus.pending]),
    ]),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        workoutRepositoryProvider.overrideWithValue(repository),
        themeSettingsStoreProvider.overrideWithValue(
          MemoryThemeSettingsStore(),
        ),
        backupServiceProvider.overrideWithValue(service),
        backupFileGatewayProvider.overrideWithValue(gateway),
      ],
      child: const MaterialApp(home: SettingsScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

/// Toca "Exportar datos" y elige una opción de la hoja.
Future<void> exportAs(WidgetTester tester, String option) async {
  await tester.tap(find.text('Exportar datos'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option));
  await tester.pumpAndSettle();
}

void main() {
  late FakeBackupService service;
  late FakeBackupFileGateway gateway;

  setUp(() {
    service = FakeBackupService();
    gateway = FakeBackupFileGateway();
  });

  testWidgets('exportar todo guarda el archivo con el contenido y avisa', (
    tester,
  ) async {
    await pumpSettings(tester, service: service, gateway: gateway);

    await exportAs(tester, 'Todo');

    expect(service.exportedScope, BackupScope.all);
    expect(
      gateway.savedFileName,
      matches(RegExp(r'^gym_app_\d{4}-\d{2}-\d{2}_\d{4}\.json$')),
    );
    expect(utf8.decode(gateway.savedBytes!), service.json);
    expect(find.text('Copia de seguridad guardada.'), findsOneWidget);
  });

  testWidgets('exportar solo rutinas lo indica en el nombre del archivo', (
    tester,
  ) async {
    await pumpSettings(tester, service: service, gateway: gateway);

    await exportAs(tester, 'Solo rutinas');

    expect(service.exportedScope, BackupScope.routines);
    expect(gateway.savedFileName, startsWith('gym_app_rutinas_'));
  });

  testWidgets('exportar solo entrenamientos lo indica en el nombre', (
    tester,
  ) async {
    await pumpSettings(tester, service: service, gateway: gateway);

    await exportAs(tester, 'Solo entrenamientos');

    expect(service.exportedScope, BackupScope.workouts);
    expect(gateway.savedFileName, startsWith('gym_app_entrenamientos_'));
  });

  testWidgets('cerrar la hoja sin elegir no exporta nada', (tester) async {
    await pumpSettings(tester, service: service, gateway: gateway);

    await tester.tap(find.text('Exportar datos'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(service.exportedScope, isNull);
    expect(gateway.savedFileName, isNull);
  });

  testWidgets('si se cancela el guardado no se avisa nada', (tester) async {
    gateway.saveResult = false;
    await pumpSettings(tester, service: service, gateway: gateway);

    await exportAs(tester, 'Todo');

    expect(find.text('Copia de seguridad guardada.'), findsNothing);
  });

  testWidgets('importar pide confirmación y reemplaza los datos', (
    tester,
  ) async {
    gateway.pickResult = utf8.encode('{"x":1}');
    await pumpSettings(tester, service: service, gateway: gateway);

    await tester.tap(find.text('Importar datos'));
    await tester.pumpAndSettle();

    // Antes de confirmar no se toca nada y el diálogo muestra ambos lados.
    expect(service.restoredJson, isNull);
    expect(find.textContaining('2 entrenamientos'), findsOneWidget);
    expect(find.textContaining('5 entrenamientos'), findsOneWidget);

    await tester.tap(find.text('Reemplazar'));
    await tester.pumpAndSettle();

    expect(service.restoredJson, '{"x":1}');
    expect(find.text('Datos importados.'), findsOneWidget);
  });

  testWidgets('importar un archivo de rutinas aclara que no toca los '
      'entrenamientos', (tester) async {
    gateway.pickResult = utf8.encode('{"x":2}');
    service.incoming = BackupSummary(
      scope: BackupScope.routines,
      rowCounts: const {'routines': 3, 'routine_exercises': 8},
      exportedAt: DateTime(2026, 12, 1),
    );
    service.current = const BackupSummary(rowCounts: {'routines': 1});
    await pumpSettings(tester, service: service, gateway: gateway);

    await tester.tap(find.text('Importar datos'));
    await tester.pumpAndSettle();

    expect(find.text('Importar rutinas'), findsOneWidget);
    expect(find.textContaining('3 rutinas'), findsOneWidget);
    expect(find.textContaining('1 rutina'), findsOneWidget);
    expect(
      find.textContaining('Tus entrenamientos no se tocan'),
      findsOneWidget,
    );

    await tester.tap(find.text('Reemplazar'));
    await tester.pumpAndSettle();

    expect(service.restoredJson, '{"x":2}');
    expect(find.text('Rutinas importadas.'), findsOneWidget);
  });

  testWidgets('un archivo inválido avisa y no pide reemplazar nada', (
    tester,
  ) async {
    gateway.pickResult = utf8.encode('cualquier cosa');
    service.inspectError = const BackupException(
      'El archivo no es una copia de seguridad válida.',
    );
    await pumpSettings(tester, service: service, gateway: gateway);

    await tester.tap(find.text('Importar datos'));
    await tester.pumpAndSettle();

    expect(
      find.text('El archivo no es una copia de seguridad válida.'),
      findsOneWidget,
    );
    expect(find.text('Reemplazar'), findsNothing);
    expect(service.restoredJson, isNull);
  });

  testWidgets('si no se elige ningún archivo no pasa nada', (tester) async {
    gateway.pickResult = null;
    await pumpSettings(tester, service: service, gateway: gateway);

    await tester.tap(find.text('Importar datos'));
    await tester.pumpAndSettle();

    expect(find.text('Reemplazar'), findsNothing);
    expect(service.restoredJson, isNull);
  });
}
