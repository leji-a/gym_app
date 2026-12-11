import 'package:gym_app/core/validation_exception.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/exercise_settings.dart';
import 'package:gym_app/models/routine_exercise.dart';
import 'package:gym_app/models/workout.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/models/workout_exercise.dart';
import 'package:gym_app/models/workout_exercise_detail.dart';
import 'package:gym_app/models/workout_set.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:sqflite/sqflite.dart';

/// Acceso a los entrenamientos (sesiones) en SQLite.
///
/// Cada operación de escritura es una transacción y se guarda al instante:
/// no existe un paso de "guardar" ni de "finalizar".
class WorkoutRepository {
  WorkoutRepository(
    this._db, {
    DateTime Function()? clock,
    ExerciseSettings Function()? defaults,
  }) : _clock = clock ?? DateTime.now,
       _defaults = defaults ?? (() => const ExerciseSettings());

  final Database _db;
  final DateTime Function() _clock;
  final ExerciseSettings Function() _defaults;

  // --- Lectura ---

  /// Devuelve el entrenamiento completo, o null si no existe.
  Future<WorkoutDetail?> getWorkout(int workoutId) {
    return _db.transaction((txn) => _loadDetail(txn, workoutId));
  }

  /// Resumen de todos los entrenamientos, del más reciente al más antiguo.
  Future<List<WorkoutSummary>> getSummaries() async {
    final rows = await _db.rawQuery('''
SELECT w.*,
  COUNT(s.id) AS total_sets,
  COALESCE(SUM(CASE WHEN s.status = 'completed' THEN 1 ELSE 0 END), 0)
    AS completed_sets,
  COALESCE(SUM(CASE WHEN s.status = 'skipped' THEN 1 ELSE 0 END), 0)
    AS skipped_sets
FROM workouts w
LEFT JOIN workout_exercises e ON e.workout_id = w.id
LEFT JOIN workout_sets s ON s.workout_exercise_id = e.id
GROUP BY w.id
ORDER BY w.started_at DESC, w.id DESC
''');
    return rows.map(WorkoutSummary.fromMap).toList();
  }

  /// Entrenamientos que se pueden retomar (no están completos).
  Future<List<WorkoutSummary>> getIncompleteSummaries() async {
    final all = await getSummaries();
    return [
      for (final summary in all)
        if (!summary.isComplete) summary,
    ];
  }

  /// Elimina un entrenamiento junto con sus ejercicios y series (el esquema
  /// lo hace en cascada). No toca la rutina de origen.
  Future<void> deleteWorkout(int workoutId) async {
    await _db.delete(Workout.table, where: 'id = ?', whereArgs: [workoutId]);
  }

  // --- Inicio de una sesión ---

  /// Crea un entrenamiento copiando una foto de la rutina.
  ///
  /// Desde ese momento la sesión es independiente de la rutina: editar o
  /// borrar la rutina no la modifica. Las series arrancan pendientes y con
  /// los valores objetivo ya cargados.
  Future<WorkoutDetail> startFromRoutine(int routineId) {
    return _db.transaction((txn) async {
      final routineRows = await txn.query(
        'routines',
        columns: ['name'],
        where: 'id = ?',
        whereArgs: [routineId],
      );
      if (routineRows.isEmpty) {
        throw StateError('La rutina $routineId no existe.');
      }
      final routineName = routineRows.single['name'] as String;

      final exerciseRows = await txn.query(
        RoutineExercise.table,
        where: 'routine_id = ?',
        whereArgs: [routineId],
        orderBy: 'position ASC, id ASC',
      );
      if (exerciseRows.isEmpty) {
        throw const ValidationException(
          'La rutina no tiene ejercicios. Agregá al menos uno para empezar.',
        );
      }
      final source = exerciseRows.map(RoutineExercise.fromMap).toList();

      final now = _clock();
      final nextRows = await txn.rawQuery(
        'SELECT COALESCE(MAX(sequence_number), 0) + 1 AS next FROM workouts',
      );
      final workoutId = await txn.insert(
        Workout.table,
        Workout(
          routineId: routineId,
          routineNameSnapshot: routineName,
          sequenceNumber: Sqflite.firstIntValue(nextRows)!,
          startedAt: now,
          lastModifiedAt: now,
        ).toMap(),
      );

      for (var i = 0; i < source.length; i++) {
        final routineExercise = source[i];
        final exerciseId = await txn.insert(
          WorkoutExercise.table,
          WorkoutExercise(
            workoutId: workoutId,
            routineExerciseId: routineExercise.id,
            nameSnapshot: routineExercise.name,
            position: i,
            measurementType: routineExercise.measurementType,
            targetSets: routineExercise.targetSets,
            targetReps: routineExercise.targetReps,
            targetDurationSeconds: routineExercise.targetDurationSeconds,
            targetWeightKg: routineExercise.targetWeightKg,
            weightMode: routineExercise.weightMode,
            sideMode: routineExercise.sideMode,
            notesSnapshot: routineExercise.notes,
          ).toMap(),
        );

        for (var number = 1; number <= routineExercise.targetSets; number++) {
          await txn.insert(
            WorkoutSet.table,
            WorkoutSet(
              workoutExerciseId: exerciseId,
              setNumber: number,
              actualWeightKg: routineExercise.targetWeightKg,
              actualReps: routineExercise.targetReps,
              actualDurationSeconds: routineExercise.targetDurationSeconds,
            ).toMap(),
          );
        }
      }

      return (await _loadDetail(txn, workoutId))!;
    });
  }

  // --- Series ---

  /// Guarda los valores y el estado de una serie (autoguardado).
  Future<void> updateSet(WorkoutSet set) async {
    final id = set.id;
    if (id == null) throw ArgumentError('La serie todavía no fue guardada.');
    _validateSet(set);

    await _db.transaction((txn) async {
      final updated = await txn.update(
        WorkoutSet.table,
        {
          'status': set.status.dbValue,
          'actual_weight_kg': set.actualWeightKg,
          'actual_reps': set.actualReps,
          'actual_duration_seconds': set.actualDurationSeconds,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      if (updated == 0) throw StateError('La serie $id no existe.');

      final rows = await txn.query(
        WorkoutSet.table,
        columns: ['workout_exercise_id'],
        where: 'id = ?',
        whereArgs: [id],
      );
      final exerciseId = rows.single['workout_exercise_id'] as int;
      await _touchWorkout(txn, await _workoutIdOfExercise(txn, exerciseId));
    });
  }

  /// Agrega una serie al final del ejercicio, copiando los valores de la
  /// última (si no hay ninguna, usa los objetivos del ejercicio).
  Future<WorkoutSet> addSet(int workoutExerciseId) {
    return _db.transaction((txn) async {
      final workoutId = await _workoutIdOfExercise(txn, workoutExerciseId);

      final exerciseRows = await txn.query(
        WorkoutExercise.table,
        where: 'id = ?',
        whereArgs: [workoutExerciseId],
      );
      final exercise = WorkoutExercise.fromMap(exerciseRows.single);

      final lastRows = await txn.query(
        WorkoutSet.table,
        where: 'workout_exercise_id = ?',
        whereArgs: [workoutExerciseId],
        orderBy: 'set_number DESC',
        limit: 1,
      );
      final last = lastRows.isEmpty
          ? null
          : WorkoutSet.fromMap(lastRows.single);

      final set = WorkoutSet(
        workoutExerciseId: workoutExerciseId,
        setNumber: (last?.setNumber ?? 0) + 1,
        actualWeightKg: last?.actualWeightKg ?? exercise.targetWeightKg,
        actualReps: last?.actualReps ?? exercise.targetReps,
        actualDurationSeconds:
            last?.actualDurationSeconds ?? exercise.targetDurationSeconds,
      );
      final id = await txn.insert(WorkoutSet.table, set.toMap());
      await _touchWorkout(txn, workoutId);

      return set.copyWith(id: id);
    });
  }

  /// Elimina una serie y renumera las restantes. Un ejercicio no puede
  /// quedarse sin series.
  Future<void> removeSet(int setId) {
    return _db.transaction((txn) async {
      final rows = await txn.query(
        WorkoutSet.table,
        columns: ['workout_exercise_id'],
        where: 'id = ?',
        whereArgs: [setId],
      );
      if (rows.isEmpty) return;
      final exerciseId = rows.single['workout_exercise_id'] as int;

      final countRows = await txn.rawQuery(
        'SELECT COUNT(*) FROM workout_sets WHERE workout_exercise_id = ?',
        [exerciseId],
      );
      if (Sqflite.firstIntValue(countRows)! <= 1) {
        throw const ValidationException(
          'Un ejercicio necesita al menos una serie.',
        );
      }

      await txn.delete(WorkoutSet.table, where: 'id = ?', whereArgs: [setId]);

      final remaining = await txn.query(
        WorkoutSet.table,
        columns: ['id'],
        where: 'workout_exercise_id = ?',
        whereArgs: [exerciseId],
        orderBy: 'set_number ASC',
      );
      for (var i = 0; i < remaining.length; i++) {
        await txn.update(
          WorkoutSet.table,
          {'set_number': i + 1},
          where: 'id = ?',
          whereArgs: [remaining[i]['id']],
        );
      }
      await _touchWorkout(txn, await _workoutIdOfExercise(txn, exerciseId));
    });
  }

  // --- Ejercicios de la sesión ---

  /// Omite todas las series pendientes del ejercicio. Las ya realizadas se
  /// conservan.
  Future<void> skipExercise(int workoutExerciseId) {
    return _convertSets(
      workoutExerciseId,
      from: SetStatus.pending,
      to: SetStatus.skipped,
    );
  }

  /// Deshace [skipExercise]: las series omitidas vuelven a pendientes.
  Future<void> reopenExercise(int workoutExerciseId) {
    return _convertSets(
      workoutExerciseId,
      from: SetStatus.skipped,
      to: SetStatus.pending,
    );
  }

  /// Guarda un nuevo orden de ejercicios solo para esta sesión. [orderedIds]
  /// debe contener exactamente los ejercicios de la sesión, cada uno una vez.
  Future<void> reorderExercises(int workoutId, List<int> orderedIds) {
    return _db.transaction((txn) async {
      final rows = await txn.query(
        WorkoutExercise.table,
        columns: ['id'],
        where: 'workout_id = ?',
        whereArgs: [workoutId],
      );
      final currentIds = rows.map((row) => row['id'] as int).toSet();

      final isSameSet =
          orderedIds.toSet().length == orderedIds.length &&
          orderedIds.length == currentIds.length &&
          currentIds.containsAll(orderedIds);
      if (!isSameSet) {
        throw const ValidationException(
          'El nuevo orden no coincide con los ejercicios de la sesión.',
        );
      }

      for (var i = 0; i < orderedIds.length; i++) {
        await txn.update(
          WorkoutExercise.table,
          {'position': i},
          where: 'id = ? AND workout_id = ?',
          whereArgs: [orderedIds[i], workoutId],
        );
      }
      await _touchWorkout(txn, workoutId);
    });
  }

  /// Agrega a la sesión un ejercicio que no estaba en la rutina, al final
  /// de la lista y con una serie pendiente. No modifica la rutina. Devuelve
  /// el id del ejercicio creado.
  Future<int> addExercise(int workoutId, String name) {
    final cleaned = name.trim();
    if (cleaned.isEmpty) {
      throw const ValidationException(
        'El nombre del ejercicio no puede estar vacío.',
      );
    }
    final defaults = _defaults();

    return _db.transaction((txn) async {
      final workoutRows = await txn.query(
        Workout.table,
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [workoutId],
      );
      if (workoutRows.isEmpty) {
        throw StateError('El entrenamiento $workoutId no existe.');
      }

      final nextRows = await txn.rawQuery(
        'SELECT COALESCE(MAX(position), -1) + 1 AS next '
        'FROM workout_exercises WHERE workout_id = ?',
        [workoutId],
      );
      final exerciseId = await txn.insert(
        WorkoutExercise.table,
        WorkoutExercise(
          workoutId: workoutId,
          nameSnapshot: cleaned,
          position: Sqflite.firstIntValue(nextRows)!,
          measurementType: MeasurementType.reps,
          targetSets: 1,
          targetReps: defaults.defaultReps,
        ).toMap(),
      );
      await txn.insert(
        WorkoutSet.table,
        WorkoutSet(
          workoutExerciseId: exerciseId,
          setNumber: 1,
          actualReps: defaults.defaultReps,
        ).toMap(),
      );
      await _touchWorkout(txn, workoutId);

      return exerciseId;
    });
  }

  // --- Auxiliares ---

  Future<void> _convertSets(
    int workoutExerciseId, {
    required SetStatus from,
    required SetStatus to,
  }) {
    return _db.transaction((txn) async {
      final workoutId = await _workoutIdOfExercise(txn, workoutExerciseId);
      await txn.update(
        WorkoutSet.table,
        {'status': to.dbValue},
        where: 'workout_exercise_id = ? AND status = ?',
        whereArgs: [workoutExerciseId, from.dbValue],
      );
      await _touchWorkout(txn, workoutId);
    });
  }

  void _validateSet(WorkoutSet set) {
    final weight = set.actualWeightKg;
    if (weight != null && weight < 0) {
      throw const ValidationException('El peso no puede ser negativo.');
    }
    final reps = set.actualReps;
    if (reps != null && reps < 0) {
      throw const ValidationException(
        'Las repeticiones no pueden ser negativas.',
      );
    }
    final duration = set.actualDurationSeconds;
    if (duration != null && duration < 0) {
      throw const ValidationException('La duración no puede ser negativa.');
    }
  }

  Future<int> _workoutIdOfExercise(
    DatabaseExecutor db,
    int workoutExerciseId,
  ) async {
    final rows = await db.query(
      WorkoutExercise.table,
      columns: ['workout_id'],
      where: 'id = ?',
      whereArgs: [workoutExerciseId],
    );
    if (rows.isEmpty) {
      throw StateError('El ejercicio $workoutExerciseId no existe.');
    }
    return rows.single['workout_id'] as int;
  }

  Future<void> _touchWorkout(DatabaseExecutor db, int workoutId) async {
    await db.update(
      Workout.table,
      {'last_modified_at': _clock().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [workoutId],
    );
  }

  Future<WorkoutDetail?> _loadDetail(DatabaseExecutor db, int workoutId) async {
    final workoutRows = await db.query(
      Workout.table,
      where: 'id = ?',
      whereArgs: [workoutId],
    );
    if (workoutRows.isEmpty) return null;

    final exerciseRows = await db.query(
      WorkoutExercise.table,
      where: 'workout_id = ?',
      whereArgs: [workoutId],
      orderBy: 'position ASC, id ASC',
    );
    final setRows = await db.rawQuery(
      '''
SELECT s.* FROM workout_sets s
JOIN workout_exercises e ON e.id = s.workout_exercise_id
WHERE e.workout_id = ?
ORDER BY s.workout_exercise_id ASC, s.set_number ASC
''',
      [workoutId],
    );

    final setsByExercise = <int, List<WorkoutSet>>{};
    for (final row in setRows) {
      final set = WorkoutSet.fromMap(row);
      setsByExercise.putIfAbsent(set.workoutExerciseId, () => []).add(set);
    }

    return WorkoutDetail(
      workout: Workout.fromMap(workoutRows.single),
      exercises: [
        for (final row in exerciseRows)
          () {
            final exercise = WorkoutExercise.fromMap(row);
            return WorkoutExerciseDetail(
              exercise: exercise,
              sets: setsByExercise[exercise.id] ?? const [],
            );
          }(),
      ],
    );
  }
}
