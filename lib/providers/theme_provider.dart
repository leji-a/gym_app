import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/models/theme_settings.dart';
import 'package:gym_app/repositories/theme_settings_store.dart';
import 'package:gym_app/theme/theme_options.dart';

/// Almacén de preferencias. Por defecto es en memoria; `main` lo reemplaza
/// por el real, y las pruebas por uno falso.
final themeSettingsStoreProvider = Provider<ThemeSettingsStore>(
  (ref) => MemoryThemeSettingsStore(),
);

class ThemeSettingsNotifier extends Notifier<ThemeSettings> {
  @override
  ThemeSettings build() => ref.read(themeSettingsStoreProvider).load();

  Future<void> setMode(AppThemeMode mode) {
    return _update(state.copyWith(mode: mode));
  }

  Future<void> setAccent(AppAccent accent) {
    return _update(state.copyWith(accent: accent));
  }

  Future<void> _update(ThemeSettings next) async {
    if (next == state) return;

    // El cambio se ve al instante; guardarlo ocurre después.
    state = next;
    try {
      await ref.read(themeSettingsStoreProvider).save(next);
    } catch (_) {
      // Si no se pudo guardar, el cambio sigue valiendo en esta sesión.
    }
  }
}

final themeSettingsProvider =
    NotifierProvider<ThemeSettingsNotifier, ThemeSettings>(
      ThemeSettingsNotifier.new,
    );
