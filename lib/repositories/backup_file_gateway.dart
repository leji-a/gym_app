/// Forma en que la app guarda y elige archivos de copia de seguridad.
///
/// Es una interfaz para poder reemplazarla en los tests por una que no abra
/// ningún selector del sistema.
abstract interface class BackupFileGateway {
  /// Pide dónde guardar el archivo. Devuelve false si se canceló.
  Future<bool> save({required String fileName, required List<int> bytes});

  /// Pide elegir un archivo y devuelve su contenido, o null si se canceló.
  Future<List<int>?> pick();
}
