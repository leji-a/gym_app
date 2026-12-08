import 'package:gym_app/database/migrations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Abre la base de datos SQLite local de la aplicación.
abstract final class AppDatabase {
  static const String fileName = 'gym_app.db';

  /// Abre (o crea) la base de datos.
  ///
  /// Los parámetros opcionales existen para las pruebas:
  /// - [path]: ubicación del archivo (o `inMemoryDatabasePath`).
  /// - [factory]: implementación de SQLite a usar.
  /// - [migrations]: lista de migraciones alternativa.
  static Future<Database> open({
    String? path,
    DatabaseFactory? factory,
    List<Migration>? migrations,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final allMigrations = migrations ?? appMigrations;
    final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), fileName);

    return dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: allMigrations.last.version,
        // SQLite trae las claves foráneas desactivadas: hay que activarlas
        // en cada conexión.
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        // Base nueva: se aplican todas las migraciones desde cero.
        onCreate: (db, version) {
          return runMigrations(db, allMigrations, from: 0, to: version);
        },
        // Base existente: solo las migraciones que faltan.
        onUpgrade: (db, oldVersion, newVersion) {
          return runMigrations(
            db,
            allMigrations,
            from: oldVersion,
            to: newVersion,
          );
        },
      ),
    );
  }
}
