import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/providers/theme_provider.dart';
import 'package:gym_app/theme/app_theme.dart';
import 'package:gym_app/theme/theme_options.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const black = Color(0xFF000000);

  group('AppTheme', () {
    test('AMOLED usa negro puro como fondo en todas las paletas', () {
      for (final accent in AppAccent.values) {
        final theme = AppTheme.build(accent: accent, mode: AppThemeMode.amoled);

        expect(theme.scaffoldBackgroundColor, black);
        expect(theme.colorScheme.surface, black);
        expect(theme.colorScheme.brightness, Brightness.dark);
      }
    });

    test('el tema oscuro no usa negro puro', () {
      final theme = AppTheme.build(
        accent: AppAccent.blue,
        mode: AppThemeMode.dark,
      );

      expect(theme.colorScheme.surface, isNot(black));
      expect(theme.colorScheme.brightness, Brightness.dark);
    });

    test('el tema claro tiene brillo claro', () {
      final theme = AppTheme.build(
        accent: AppAccent.blue,
        mode: AppThemeMode.light,
      );

      expect(theme.colorScheme.brightness, Brightness.light);
    });

    test('cada paleta genera un color primario distinto', () {
      final primaries = {
        for (final accent in AppAccent.values)
          AppTheme.build(
            accent: accent,
            mode: AppThemeMode.dark,
          ).colorScheme.primary,
      };

      expect(primaries.length, AppAccent.values.length);
    });
  });

  group('themeSettingsProvider', () {
    test('arranca en oscuro y azul', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final settings = container.read(themeSettingsProvider);

      expect(settings.mode, AppThemeMode.dark);
      expect(settings.accent, AppAccent.blue);
    });

    test('cambiar el color no modifica el modo y viceversa', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(themeSettingsProvider.notifier);

      notifier.setMode(AppThemeMode.amoled);
      notifier.setAccent(AppAccent.green);

      final settings = container.read(themeSettingsProvider);
      expect(settings.mode, AppThemeMode.amoled);
      expect(settings.accent, AppAccent.green);
    });
  });
}
