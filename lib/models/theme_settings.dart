import 'package:gym_app/theme/theme_options.dart';

/// Preferencias de apariencia: modo (claro, oscuro, AMOLED) y color de acento.
class ThemeSettings {
  const ThemeSettings({
    this.mode = AppThemeMode.dark,
    this.accent = AppAccent.blue,
  });

  /// Reconstruye las preferencias desde los nombres guardados. Si falta un
  /// valor o ya no existe (por ejemplo, tras una actualización), usa el
  /// predeterminado en lugar de fallar.
  factory ThemeSettings.fromNames({String? mode, String? accent}) {
    const defaults = ThemeSettings();
    return ThemeSettings(
      mode: AppThemeMode.values.asNameMap()[mode] ?? defaults.mode,
      accent: AppAccent.values.asNameMap()[accent] ?? defaults.accent,
    );
  }

  final AppThemeMode mode;
  final AppAccent accent;

  ThemeSettings copyWith({AppThemeMode? mode, AppAccent? accent}) {
    return ThemeSettings(
      mode: mode ?? this.mode,
      accent: accent ?? this.accent,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ThemeSettings &&
        other.mode == mode &&
        other.accent == accent;
  }

  @override
  int get hashCode => Object.hash(mode, accent);
}
