import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/app.dart';
import 'package:gym_app/providers/database_provider.dart';
import 'package:gym_app/providers/theme_provider.dart';
import 'package:gym_app/repositories/theme_settings_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/test_database.dart';

/// Deja que las consultas reales a la base terminen.
///
/// Los tests de widgets usan un reloj falso: las consultas a SQLite
/// necesitan tiempo real para responder, por eso se alternan pausas reales
/// con fotogramas.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pump(const Duration(seconds: 1));
}

/// Abre la app con una base de datos en memoria, ejecuta [body] y la cierra
/// ordenadamente (primero el árbol de widgets, después la base).
Future<void> withApp(WidgetTester tester, Future<void> Function() body) async {
  final Database db = (await tester.runAsync(openTestDatabase))!;

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        themeSettingsStoreProvider.overrideWithValue(
          MemoryThemeSettingsStore(),
        ),
      ],
      child: const GymApp(),
    ),
  );
  await settle(tester);

  await body();

  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(db.close);
}

int selectedTab(WidgetTester tester) {
  return tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
}

void main() {
  testWidgets('muestra las cuatro secciones de la navegación inferior', (
    tester,
  ) async {
    await withApp(tester, () async {
      for (final label in ['Inicio', 'Rutinas', 'Historial', 'Progreso']) {
        expect(find.text(label), findsWidgets);
      }
      expect(selectedTab(tester), 0);
    });
  });

  testWidgets('cambia de sección al tocar un destino', (tester) async {
    await withApp(tester, () async {
      await tester.tap(find.text('Rutinas').last);
      await settle(tester);
      expect(selectedTab(tester), 1);

      await tester.tap(find.text('Historial').last);
      await settle(tester);
      expect(selectedTab(tester), 2);

      await tester.tap(find.text('Progreso').last);
      await settle(tester);
      expect(selectedTab(tester), 3);
    });
  });

  testWidgets('abre la configuración desde Inicio', (tester) async {
    await withApp(tester, () async {
      await tester.tap(find.byTooltip('Configuración'));
      await settle(tester);

      expect(find.text('Tema'), findsOneWidget);
      expect(find.text('Color de acentuación'), findsOneWidget);
    });
  });
}
