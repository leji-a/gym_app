import 'package:material_ui/material_ui.dart';

/// Modos de apariencia disponibles.
enum AppThemeMode {
  light('Claro'),
  dark('Oscuro'),
  amoled('AMOLED');

  const AppThemeMode(this.label);

  /// Texto que se muestra al usuario.
  final String label;
}

/// Colores de acentuación disponibles.
///
/// Para agregar una paleta nueva basta con añadir una entrada a este enum:
/// el resto de la aplicación toma los colores desde el tema.
enum AppAccent {
  blue('Azul', Color(0xFF2962FF)),
  green('Verde', Color(0xFF2E7D32)),
  violet('Violeta', Color(0xFF6750A4)),
  orange('Naranja', Color(0xFFEF6C00)),
  pink('Rosa', Color(0xFFD81B60));

  const AppAccent(this.label, this.seedColor);

  /// Texto que se muestra al usuario.
  final String label;

  /// Color base a partir del cual Material 3 genera toda la paleta.
  final Color seedColor;
}
