import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

/// Acceso a la base de datos abierta.
///
/// Se sobrescribe en `main()` (y en las pruebas) con la base ya abierta,
/// para que el resto de la app la reciba lista, sin tener que esperarla.
final databaseProvider = Provider<Database>((ref) {
  throw UnimplementedError(
    'databaseProvider debe sobrescribirse con una base de datos abierta.',
  );
});
