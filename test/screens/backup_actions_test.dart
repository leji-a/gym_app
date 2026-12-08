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

void main() {
  late FakeBackupService service;
  late FakeBackupFileGateway gateway;

  setUp(() {
    service = FakeBackupService();
    gateway = FakeBackupFileGateway();
  });

  testWidgets('exportar guarda el archivo con el contenido y avisa', (
    tester,
  ) async {
    await pumpSettings(tester, service: service, gateway: gateway);

    await tester.tap(find.text('Exportar datos'));
    await tester.pumpAndSettle();

    expect(
      gateway.savedFileName,
      matches(RegExp(r'^gym_app_\d{4}-\d{2}-\d{2}_\d{4}\.json$')),
    );
    expect(utf8.decode(gateway.savedBytes!), service.json);
    expect(find.text('Copia de seguridad guardada.'), findsOneWidget);
  });

  testWidgets('si se cancela el guardado no se avisa nada', (tester) async {
    gateway.saveResult = false;
    await pumpSettings(tester, service: service, gateway: gateway);

    await tester.tap(find.text('Exportar datos'));
    await tester.pumpAndSettle();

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
