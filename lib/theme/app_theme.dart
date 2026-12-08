import 'package:material_ui/material_ui.dart';
import 'package:gym_app/theme/theme_options.dart';

/// Construye el [ThemeData] de la aplicación.
///
/// Es la única parte del proyecto donde se definen colores. El resto de los
/// widgets debe leerlos con `Theme.of(context).colorScheme`.
abstract final class AppTheme {
  static ThemeData build({
    required AppAccent accent,
    required AppThemeMode mode,
  }) {
    final brightness = mode == AppThemeMode.light
        ? Brightness.light
        : Brightness.dark;

    var scheme = ColorScheme.fromSeed(
      seedColor: accent.seedColor,
      brightness: brightness,
    );

    if (mode == AppThemeMode.amoled) {
      scheme = _toAmoled(scheme);
    }

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0,
      ),
    );
  }

  /// Convierte un esquema oscuro en AMOLED: fondo negro puro y superficies
  /// secundarias en tonos muy oscuros para que se distingan entre sí.
  static ColorScheme _toAmoled(ColorScheme base) {
    return base.copyWith(
      surface: Colors.black,
      surfaceContainerLowest: Colors.black,
      surfaceContainerLow: const Color(0xFF0B0B0B),
      surfaceContainer: const Color(0xFF121212),
      surfaceContainerHigh: const Color(0xFF1A1A1A),
      surfaceContainerHighest: const Color(0xFF242424),
    );
  }
}
