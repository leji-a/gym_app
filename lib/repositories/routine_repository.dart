import 'package:gym_app/core/validation_exception.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/exercise_settings.dart';
import 'package:gym_app/models/routine.dart';
import 'package:gym_app/models/routine_exercise.dart';
import 'package:gym_app/models/routine_with_exercises.dart';
import 'package:sqflite/sqflite.dart';

/// Acceso a las rutinas y sus ejercicios en SQLite.
///
/// Toda la escritura ocurre dentro de transacciones: o se aplican todos los
/// pasos de una operación, o ninguno.
class RoutineRepository {
  RoutineRepository(
    this._db, {
    DateTime Function()? clock,
    ExerciseSettings Function()? defaults,
  }) : _clock = clock ?? DateTime.now,
       _defaults = defaults ?? (() => const ExerciseSettings());

  final Database _db;
  final DateTime Function() _clock;

  /// Valores iniciales de un ejercicio nuevo (se leen cada vez, así un
  /// cambio en Configuración se aplica sin reiniciar).
  final ExerciseSettings Function() _defaults;

  /// Devuelve todas las rutinas con sus ejercicios, en orden.
  Future<List<RoutineWithExercises>> getAll() {
    return _db.transaction((txn) async {
      final routineRows = await txn.query(
        Routine.table,
        orderBy: 'position ASC, id ASC',
      );
      final exerciseRows = await txn.query(
        RoutineExercise.table,
        orderBy: 'routine_id ASC, position ASC, id ASC',
      );

      final byRoutine = <int, List<RoutineExercise>>{};
      for (final row in exerciseRows) {
        final exercise = RoutineExercise.fromMap(row);
        byRoutine.putIfAbsent(exercise.routineId, () => []).add(exercise);
      }

      return [
        for (final row in routineRows)
          () {
            final routine = Routine.fromMap(row);
            return RoutineWithExercises(
              routine: routine,
              exercises: byRoutine[routine.id] ?? const [],
            );
          }(),
      ];
    });
  }

  /// Crea una rutina al final de la lista.
  Future<RoutineWithExercises> createRoutine(String name) async {
    final cleanName = _requireName(
      name,
      'El nombre de la rutina no puede estar vacío.',
    );

    return _db.transaction((txn) async {
      final now = _clock();
      final rows = await txn.rawQuery(
        'SELECT COALESCE(MAX(position), -1) + 1 AS next FROM routines',
      );
      final routine = Routine(
        name: cleanName,
        createdAt: now,
        updatedAt: now,
        position: Sqflite.firstIntValue(rows)!,
      );
      final id = await txn.insert(Routine.table, routine.toMap());

      return RoutineWithExercises(
        routine: routine.copyWith(id: id),
        exercises: const [],
      );
    });
  }

  Future<void> renameRoutine(int routineId, String name) async {
    final cleanName = _requireName(
      name,
      'El nombre de la rutina no puede estar vacío.',
    );

    final updated = await _db.update(
      Routine.table,
      {'name': cleanName, 'updated_at': _clock().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [routineId],
    );
    if (updated == 0) throw StateError('La rutina $routineId no existe.');
  }

  /// Elimina la rutina y sus ejercicios. Los entrenamientos ya realizados se
  /// conservan (ver el esquema: `ON DELETE SET NULL`).
  Future<void> deleteRoutine(int routineId) async {
    await _db.delete(Routine.table, where: 'id = ?', whereArgs: [routineId]);
  }

  /// Agrega un ejercicio al final de la rutina con valores iniciales.
  Future<RoutineExercise> addExercise(int routineId, String name) async {
    final cleanName = _requireName(
      name,
      'El nombre del ejercicio no puede estar vacío.',
    );

    final defaults = _defaults();

    return _db.transaction((txn) async {
      final rows = await txn.rawQuery(
        'SELECT COALESCE(MAX(position), -1) + 1 AS next '
        'FROM routine_exercises WHERE routine_id = ?',
        [routineId],
      );
      final exercise = RoutineExercise(
        routineId: routineId,
        name: cleanName,
        position: Sqflite.firstIntValue(rows)!,
        measurementType: MeasurementType.reps,
        targetSets: defaults.defaultSets,
        targetReps: defaults.defaultReps,
      );
      final id = await txn.insert(RoutineExercise.table, exercise.toMap());
      await _touchRoutine(txn, routineId);

      return exercise.copyWith(id: id);
    });
  }

  /// Guarda los cambios de un ejercicio. No modifica su posición ni su
  /// rutina: para eso existe [reorderExercises].
  Future<void> updateExercise(RoutineExercise exercise) async {
    final id = exercise.id;
    if (id == null) {
      throw ArgumentError('El ejercicio todavía no fue guardado.');
    }
    final clean = _validated(exercise);

    await _db.transaction((txn) async {
      final values = clean.toMap()
        ..remove('id')
        ..remove('routine_id')
        ..remove('position');

      final updated = await txn.update(
        RoutineExercise.table,
        values,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (updated == 0) throw StateError('El ejercicio $id no existe.');
      await _touchRoutine(txn, clean.routineId);
    });
  }

  /// Elimina un ejercicio y deja las posiciones restantes consecutivas.
  Future<void> deleteExercise(int exerciseId) {
    return _db.transaction((txn) async {
      final rows = await txn.query(
        RoutineExercise.table,
        columns: ['routine_id'],
        where: 'id = ?',
        whereArgs: [exerciseId],
      );
      if (rows.isEmpty) return;

      final routineId = rows.single['routine_id'] as int;
      await txn.delete(
        RoutineExercise.table,
        where: 'id = ?',
        whereArgs: [exerciseId],
      );
      await _renumberExercises(txn, routineId);
      await _touchRoutine(txn, routineId);
    });
  }

  /// Guarda un nuevo orden de ejercicios. [orderedIds] debe contener
  /// exactamente los ejercicios de la rutina, cada uno una vez.
  Future<void> reorderExercises(int routineId, List<int> orderedIds) {
    return _db.transaction((txn) async {
      final rows = await txn.query(
        RoutineExercise.table,
        columns: ['id'],
        where: 'routine_id = ?',
        whereArgs: [routineId],
      );
      final currentIds = rows.map((row) => row['id'] as int).toSet();

      final isSameSet =
          orderedIds.toSet().length == orderedIds.length &&
          orderedIds.length == currentIds.length &&
          currentIds.containsAll(orderedIds);
      if (!isSameSet) {
        throw const ValidationException(
          'El nuevo orden no coincide con los ejercicios de la rutina.',
        );
      }

      for (var i = 0; i < orderedIds.length; i++) {
        await txn.update(
          RoutineExercise.table,
          {'position': i},
          where: 'id = ? AND routine_id = ?',
          whereArgs: [orderedIds[i], routineId],
        );
      }
      await _touchRoutine(txn, routineId);
    });
  }

  // --- Auxiliares ---

  String _requireName(String name, String message) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ValidationException(message);
    return trimmed;
  }

  RoutineExercise _validated(RoutineExercise exercise) {
    final name = _requireName(
      exercise.name,
      'El nombre del ejercicio no puede estar vacío.',
    );

    if (exercise.targetSets < 1) {
      throw const ValidationException('Las series deben ser al menos 1.');
    }

    final isReps = exercise.measurementType == MeasurementType.reps;
    final target = isReps
        ? exercise.targetReps
        : exercise.targetDurationSeconds;
    if (target == null || target < 1) {
      throw ValidationException(
        isReps
            ? 'Las repeticiones objetivo deben ser al menos 1.'
            : 'La duración objetivo debe ser de al menos 1 segundo.',
      );
    }

    final weight = exercise.targetWeightKg;
    if (weight != null && weight < 0) {
      throw const ValidationException('El peso no puede ser negativo.');
    }

    return exercise.copyWith(name: name);
  }

  Future<void> _touchRoutine(DatabaseExecutor db, int routineId) async {
    await db.update(
      Routine.table,
      {'updated_at': _clock().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [routineId],
    );
  }

  Future<void> _renumberExercises(DatabaseExecutor db, int routineId) async {
    final rows = await db.query(
      RoutineExercise.table,
      columns: ['id'],
      where: 'routine_id = ?',
      whereArgs: [routineId],
      orderBy: 'position ASC, id ASC',
    );
    for (var i = 0; i < rows.length; i++) {
      await db.update(
        RoutineExercise.table,
        {'position': i},
        where: 'id = ?',
        whereArgs: [rows[i]['id']],
      );
    }
  }
}
