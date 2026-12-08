import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/app.dart';
import 'package:gym_app/database/app_database.dart';
import 'package:gym_app/providers/database_provider.dart';
import 'package:gym_app/providers/theme_provider.dart';
import 'package:gym_app/repositories/theme_settings_store.dart';
import 'package:gym_app/screens/startup_error_screen.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final database = await AppDatabase.open();
    final themeStore = await _openThemeStore();

    runApp(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          themeSettingsStoreProvider.overrideWithValue(themeStore),
        ],
        child: const GymApp(),
      ),
    );
  } catch (error) {
    runApp(StartupErrorApp(error: error));
  }
}

/// El tema no es crítico: si no se puede leer, la app arranca igual con el
/// tema predeterminado en lugar de mostrar una pantalla de error.
Future<ThemeSettingsStore> _openThemeStore() async {
  try {
    return await PreferencesThemeSettingsStore.open();
  } catch (_) {
    return MemoryThemeSettingsStore();
  }
}
