import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/app_info.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/providers/theme_provider.dart';
import 'package:gym_app/providers/workout_providers.dart';
import 'package:gym_app/repositories/theme_settings_store.dart';
import 'package:gym_app/screens/settings_screen.dart';
import 'package:gym_app/theme/theme_options.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_workout_repository.dart';

Future<ProviderContainer> pumpSettings(WidgetTester tester) async {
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
      ],
      child: const MaterialApp(home: SettingsScreen()),
    ),
  );
  await tester.pumpAndSettle();

  return ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));
}

void main() {
  testWidgets('muestra las secciones y la versión de la app', (tester) async {
    await pumpSettings(tester);

    expect(find.text('Configuración'), findsOneWidget);
    expect(find.text('Tema'), findsOneWidget);
    expect(find.text('Color de acentuación'), findsOneWidget);
    expect(find.text('Acerca de'), findsOneWidget);
    expect(find.text('Versión $appVersion'), findsOneWidget);
    expect(find.text('Funciona sin conexión'), findsOneWidget);
  });

  testWidgets('exportar e importar están disponibles', (tester) async {
    await pumpSettings(tester);

    for (final title in ['Exportar datos', 'Importar datos']) {
      final tile = tester.widget<ListTile>(
        find.widgetWithText(ListTile, title),
      );
      expect(tile.enabled, isTrue);
      expect(tile.onTap, isNotNull);
    }
    expect(find.text('Próximamente'), findsNothing);
  });

  testWidgets('muestra cuántos entrenamientos y series hay guardados', (
    tester,
  ) async {
    await pumpSettings(tester);

    Finder valueOf(String title) {
      return find.descendant(
        of: find.widgetWithText(ListTile, title),
        matching: find.text('1'),
      );
    }

    expect(valueOf('Entrenamientos registrados'), findsOneWidget);
    expect(valueOf('Series realizadas'), findsOneWidget);
  });

  testWidgets('elegir un modo de tema lo aplica', (tester) async {
    final container = await pumpSettings(tester);

    await tester.tap(find.text('AMOLED'));
    await tester.pumpAndSettle();

    expect(container.read(themeSettingsProvider).mode, AppThemeMode.amoled);
  });

  testWidgets('elegir un color de acento lo aplica', (tester) async {
    final container = await pumpSettings(tester);

    await tester.tap(find.text(AppAccent.green.label));
    await tester.pumpAndSettle();

    expect(container.read(themeSettingsProvider).accent, AppAccent.green);
  });
}
