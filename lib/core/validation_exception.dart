/// Error de validación con un mensaje apto para mostrar al usuario.
class ValidationException implements Exception {
  const ValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}
