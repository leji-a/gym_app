import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/theme_settings.dart';
import 'package:gym_app/providers/theme_provider.dart';
import 'package:gym_app/repositories/theme_settings_store.dart';
import 'package:gym_app/theme/theme_options.dart';

/// Almacén falso que cuenta los guardados y puede fallar a pedido.
class FakeStore implements ThemeSettingsStore {
  FakeStore([this.stored = const ThemeSettings()]);

  ThemeSettings stored;
  int saves = 0;
  bool failing = false;

  @override
  ThemeSettings load() => stored;

  @override
  Future<void> save(ThemeSettings settings) async {
    if (failing) throw StateError('disco lleno');
    saves++;
    stored = settings;
  }
}

void main() {
  ProviderContainer containerWith(FakeStore store) {
    final container = ProviderContainer(
      overrides: [themeSettingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('ThemeSettings', () {
    test('por defecto es oscuro y azul', () {
      const settings = ThemeSettings();

      expect(settings.mode, AppThemeMode.dark);
      expect(settings.accent, AppAccent.blue);
    });

    test('fromNames lee los valores guardados', () {
      final settings = ThemeSettings.fromNames(mode: 'amoled', accent: 'pink');

      expect(settings.mode, AppThemeMode.amoled);
      expect(settings.accent, AppAccent.pink);
    });

    test('fromNames usa los predeterminados si falta o no existe un valor', () {
      final settings = ThemeSettings.fromNames(mode: 'inexistente');

      expect(settings.mode, AppThemeMode.dark);
      expect(settings.accent, AppAccent.blue);
    });
  });

  group('ThemeSettingsNotifier', () {
    test('arranca con lo que hay guardado', () {
      final store = FakeStore(
        const ThemeSettings(mode: AppThemeMode.amoled, accent: AppAccent.green),
      );
      final container = containerWith(store);

      final settings = container.read(themeSettingsProvider);

      expect(settings.mode, AppThemeMode.amoled);
      expect(settings.accent, AppAccent.green);
    });

    test('cambiar el modo se guarda', () async {
      final store = FakeStore();
      final container = containerWith(store);

      await container
          .read(themeSettingsProvider.notifier)
          .setMode(AppThemeMode.light);

      expect(container.read(themeSettingsProvider).mode, AppThemeMode.light);
      expect(store.stored.mode, AppThemeMode.light);
    });

    test('cambiar el acento se guarda sin tocar el modo', () async {
      final store = FakeStore(const ThemeSettings(mode: AppThemeMode.amoled));
      final container = containerWith(store);

      await container
          .read(themeSettingsProvider.notifier)
          .setAccent(AppAccent.violet);

      expect(store.stored.accent, AppAccent.violet);
      expect(store.stored.mode, AppThemeMode.amoled);
    });

    test('elegir el valor que ya está no vuelve a guardar', () async {
      final store = FakeStore();
      final container = containerWith(store);

      await container
          .read(themeSettingsProvider.notifier)
          .setMode(AppThemeMode.dark);

      expect(store.saves, 0);
    });

    test('si guardar falla, el cambio sigue valiendo en pantalla', () async {
      final store = FakeStore()..failing = true;
      final container = containerWith(store);

      await container
          .read(themeSettingsProvider.notifier)
          .setAccent(AppAccent.orange);

      expect(container.read(themeSettingsProvider).accent, AppAccent.orange);
    });
  });
}
