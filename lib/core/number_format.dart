/// Muestra un número sin decimales innecesarios: 55.0 -> "55", 17.5 -> "17.5".
String formatNumber(double value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toString();
}

/// Convierte el texto escrito por el usuario en número.
///
/// Acepta coma o punto como separador decimal. Devuelve null si el texto
/// está vacío o no es un número.
double? parseNumber(String text) {
  final cleaned = text.trim().replaceAll(',', '.');
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}
