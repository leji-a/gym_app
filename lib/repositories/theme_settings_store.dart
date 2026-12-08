import 'package:gym_app/models/theme_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dónde se guardan las preferencias de apariencia.
abstract interface class ThemeSettingsStore {
  /// Lectura inmediata (los datos ya están cargados en memoria).
  ThemeSettings load();

  Future<void> save(ThemeSettings settings);
}

/// Almacén en memoria: valor por defecto de la app y base de las pruebas.
/// No sobrevive al cierre de la app.
class MemoryThemeSettingsStore implements ThemeSettingsStore {
  MemoryThemeSettingsStore([this._settings = const ThemeSettings()]);

  ThemeSettings _settings;

  @override
  ThemeSettings load() => _settings;

  @override
  Future<void> save(ThemeSettings settings) async {
    _settings = settings;
  }
}

/// Almacén real: guarda en el teléfono con shared_preferences.
class PreferencesThemeSettingsStore implements ThemeSettingsStore {
  PreferencesThemeSettingsStore(this._prefs);

  static const String modeKey = 'theme_mode';
  static const String accentKey = 'theme_accent';

  final SharedPreferencesWithCache _prefs;

  /// Abre el almacén. Se llama una vez al iniciar la app.
  static Future<PreferencesThemeSettingsStore> open() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {modeKey, accentKey},
      ),
    );
    return PreferencesThemeSettingsStore(prefs);
  }

  @override
  ThemeSettings load() {
    return ThemeSettings.fromNames(
      mode: _prefs.getString(modeKey),
      accent: _prefs.getString(accentKey),
    );
  }

  @override
  Future<void> save(ThemeSettings settings) async {
    await _prefs.setString(modeKey, settings.mode.name);
    await _prefs.setString(accentKey, settings.accent.name);
  }
}
