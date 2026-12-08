/// Normaliza el nombre de un ejercicio para agrupar sus registros.
///
/// Ignora diferencias de mayúsculas y de espacios (al inicio, al final o
/// repetidos). Conserva los acentos: "Búlgaras" y "Bulgaras" se consideran
/// nombres distintos.
String normalizeExerciseName(String name) {
  return name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
}
