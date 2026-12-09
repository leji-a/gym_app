import 'dart:convert';

import 'package:gym_app/core/app_info.dart';
import 'package:gym_app/models/workout.dart';
import 'package:sqflite/sqflite.dart';

/// Marca que identifica a los archivos de copia de seguridad de la app.
const String backupFormat = 'gym_app_backup';

/// Versión del formato del archivo (no de la base de datos).
const int backupFormatVersion = 1;

/// Qué datos incluye un archivo de copia.
enum BackupScope {
  /// Todo: rutinas y entrenamientos.
  all(null),

  /// Solo las rutinas y sus ejercicios.
  routines({'routines', 'routine_exercises'}),

  /// Solo los entrenamientos, con sus ejercicios y series.
  workouts({'workouts', 'workout_exercises', 'workout_sets'});

  const BackupScope(this.tables);

  /// Tablas que abarca; null significa todas.
  final Set<String>? tables;

  bool includes(String table) => tables?.contains(table) ?? true;
}

/// Problema con una copia de seguridad. El mensaje está pensado para
/// mostrárselo a la persona.
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Resumen del contenido de una copia, o de los datos actuales.
class BackupSummary {
  const BackupSummary({
    required this.rowCounts,
    this.exportedAt,
    this.appVersion,
    this.scope = BackupScope.all,
  });

  /// Cantidad de filas por tabla.
  final Map<String, int> rowCounts;
  final DateTime? exportedAt;
  final String? appVersion;

  /// Qué datos trae el archivo.
  final BackupScope scope;

  int count(String table) => rowCounts[table] ?? 0;

  int get workouts => count(Workout.table);
  int get routines => count('routines');
}

/// Nombre sugerido para el archivo: `gym_app_2026-12-08_0104.json`. Si es
/// una copia parcial, el nombre lo indica (`gym_app_rutinas_...`).
String backupFileName(DateTime now, {BackupScope scope = BackupScope.all}) {
  String two(int value) => value.toString().padLeft(2, '0');
  final prefix = switch (scope) {
    BackupScope.all => 'gym_app',
    BackupScope.routines => 'gym_app_rutinas',
    BackupScope.workouts => 'gym_app_entrenamientos',
  };
  return '${prefix}_${now.year}-${two(now.month)}-${two(now.day)}_'
      '${two(now.hour)}${two(now.minute)}.json';
}

class _ParsedBackup {
  _ParsedBackup({
    required this.scope,
    required this.tables,
    required this.exportedAt,
    required this.appVersion,
  });

  final BackupScope scope;
  final Map<String, List<Map<String, Object?>>> tables;
  final DateTime? exportedAt;
  final String? appVersion;
}

/// Exporta e importa los datos de la app como un archivo JSON.
///
/// Trabaja con las tablas tal como están en la base, sin conocer cada modelo:
/// si el esquema crece, las copias lo siguen automáticamente.
class BackupService {
  BackupService(this._db);

  final Database _db;

  /// Los datos indicados por [scope] como texto JSON.
  Future<String> export({
    BackupScope scope = BackupScope.all,
    DateTime? now,
  }) async {
    final tables = <String, Object?>{};
    await _db.transaction((txn) async {
      for (final name in await _userTables(txn)) {
        if (!scope.includes(name)) continue;
        tables[name] = await txn.rawQuery('SELECT * FROM "$name"');
      }
    });

    return jsonEncode({
      'format': backupFormat,
      'formatVersion': backupFormatVersion,
      'dbVersion': await _db.getVersion(),
      'scope': scope.name,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'appVersion': appVersion,
      'tables': tables,
    });
  }

  /// Valida [json] y devuelve qué contiene, sin modificar nada.
  Future<BackupSummary> inspect(String json) async {
    final parsed = await _parse(json);
    return BackupSummary(
      scope: parsed.scope,
      rowCounts: {
        for (final entry in parsed.tables.entries)
          entry.key: entry.value.length,
      },
      exportedAt: parsed.exportedAt,
      appVersion: parsed.appVersion,
    );
  }

  /// Qué hay guardado ahora mismo.
  Future<BackupSummary> currentSummary() async {
    final counts = <String, int>{};
    for (final name in await _userTables(_db)) {
      counts[name] =
          Sqflite.firstIntValue(
            await _db.rawQuery('SELECT COUNT(*) FROM "$name"'),
          ) ??
          0;
    }
    return BackupSummary(rowCounts: counts);
  }

  /// Reemplaza los datos que trae [json] (todo, solo rutinas o solo
  /// entrenamientos). Lo que el archivo no trae no se toca.
  ///
  /// Es todo o nada: si algo falla, los datos actuales quedan como estaban.
  Future<void> restore(String json) async {
    final parsed = await _parse(json);

    // Con las claves foráneas apagadas las tablas se cargan en cualquier
    // orden; al final se comprueba que todo quedó consistente. Este PRAGMA no
    // tiene efecto dentro de una transacción, por eso va afuera.
    await _db.execute('PRAGMA foreign_keys = OFF');
    try {
      await _db.transaction((txn) async {
        for (final name in parsed.tables.keys) {
          await txn.execute('DELETE FROM "$name"');
        }

        final batch = txn.batch();
        for (final entry in parsed.tables.entries) {
          for (final row in entry.value) {
            batch.insert(entry.key, row);
          }
        }
        await batch.commit(noResult: true);

        if (parsed.scope != BackupScope.all) {
          // Los ids de rutina del archivo pueden venir de otro teléfono: los
          // entrenamientos se desvinculan de sus rutinas para no asociarlos
          // a una equivocada. Conservan su nombre y todos sus datos.
          await txn.execute('UPDATE workouts SET routine_id = NULL');
          await txn.execute(
            'UPDATE workout_exercises SET routine_exercise_id = NULL',
          );
        }

        final broken = await txn.rawQuery('PRAGMA foreign_key_check');
        if (broken.isNotEmpty) {
          throw const BackupException(
            'La copia está incompleta o inconsistente (hay datos que '
            'apuntan a otros que no existen). No se importó nada.',
          );
        }
      });
    } on BackupException {
      rethrow;
    } on DatabaseException catch (error) {
      throw BackupException(
        'No se pudo importar la copia y no se cambió nada. ($error)',
      );
    } finally {
      await _db.execute('PRAGMA foreign_keys = ON');
    }
  }

  // --- Lectura y validación del archivo ---

  Future<_ParsedBackup> _parse(String json) async {
    const invalid = BackupException(
      'El archivo no es una copia de seguridad válida.',
    );

    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      throw invalid;
    }
    if (decoded is! Map<String, dynamic> || decoded['format'] != backupFormat) {
      throw invalid;
    }

    final formatVersion = decoded['formatVersion'];
    if (formatVersion != backupFormatVersion) {
      throw BackupException(
        'El formato de la copia ($formatVersion) no es compatible con esta '
        'versión de la app.',
      );
    }

    final dbVersion = decoded['dbVersion'];
    if (dbVersion is! int) throw invalid;
    if (dbVersion > await _db.getVersion()) {
      throw const BackupException(
        'La copia se creó con una versión más nueva de la app. Actualizá la '
        'app para poder importarla.',
      );
    }

    // Los archivos anteriores no tienen "scope": eran copias completas.
    final rawScope = decoded['scope'];
    final BackupScope scope;
    if (rawScope == null) {
      scope = BackupScope.all;
    } else {
      final matches = BackupScope.values.where((s) => s.name == rawScope);
      if (matches.isEmpty) throw invalid;
      scope = matches.first;
    }

    final rawTables = decoded['tables'];
    if (rawTables is! Map<String, dynamic>) throw invalid;

    final expectedTables = [
      for (final name in await _userTables(_db))
        if (scope.includes(name)) name,
    ];
    final sameTables =
        rawTables.length == expectedTables.length &&
        expectedTables.every(rawTables.containsKey);
    if (!sameTables) {
      throw const BackupException(
        'La copia no coincide con la estructura de datos de la app.',
      );
    }

    final tables = <String, List<Map<String, Object?>>>{};
    for (final name in expectedTables) {
      final columns = (await _columnNames(_db, name)).toSet();
      final rawRows = rawTables[name];
      if (rawRows is! List) throw invalid;

      final rows = <Map<String, Object?>>[];
      for (final raw in rawRows) {
        if (raw is! Map<String, dynamic>) throw invalid;
        for (final entry in raw.entries) {
          if (!columns.contains(entry.key)) {
            throw BackupException(
              'La copia trae datos que esta versión de la app no reconoce '
              '("$name.${entry.key}").',
            );
          }
          final value = entry.value;
          if (value != null && value is! num && value is! String) {
            throw invalid;
          }
        }
        rows.add(Map<String, Object?>.of(raw));
      }
      tables[name] = rows;
    }

    final exportedAt = decoded['exportedAt'];
    final version = decoded['appVersion'];
    return _ParsedBackup(
      scope: scope,
      tables: tables,
      exportedAt: exportedAt is String ? DateTime.tryParse(exportedAt) : null,
      appVersion: version is String ? version : null,
    );
  }

  /// Tablas de la app (sin las internas de SQLite ni de Android), ordenadas.
  Future<List<String>> _userTables(DatabaseExecutor db) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final names = <String>[];
    for (final row in rows) {
      final name = row['name'] as String;
      if (!name.startsWith('sqlite_') && !name.startsWith('android_')) {
        names.add(name);
      }
    }
    names.sort();
    return names;
  }

  Future<List<String>> _columnNames(DatabaseExecutor db, String table) async {
    final rows = await db.rawQuery('PRAGMA table_info("$table")');
    return [for (final row in rows) row['name'] as String];
  }
}
