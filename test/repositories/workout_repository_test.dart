import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/validation_exception.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/repositories/routine_repository.dart';
import 'package:gym_app/repositories/workout_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_database.dart';

void main() {
  late Database db;
  late RoutineRepository routines;
  late WorkoutRepository workouts;
  late int routineId;
  var now = DateTime(2026, 12, 6, 10);

  setUp(() async {
    now = DateTime(2026, 12, 6, 10);
    db = await openTestDatabase();
    routines = RoutineRepository(db);
    workouts = WorkoutRepository(db, clock: () => now);
    routineId = await createRoutineWithExercises(routines);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> markAll(WorkoutDetail workout, SetStatus status) async {
    for (final exercise in workout.exercises) {
      for (final set in exercise.sets) {
        await workouts.updateSet(set.copyWith(status: status));
      }
    }
  }

  Future<WorkoutDetail> reload(WorkoutDetail workout) async {
    return (await workouts.getWorkout(workout.id))!;
  }

  group('iniciar un entrenamiento', () {
    test(
      'copia nombre, orden, series y valores objetivo de la rutina',
      () async {
        final workout = await workouts.startFromRoutine(routineId);

        expect(workout.workout.routineNameSnapshot, 'Piernas');
        expect(workout.workout.routineId, routineId);
        expect(workout.workout.sequenceNumber, 1);
        expect(workout.workout.startedAt, now);
        expect(workout.exercises.map((e) => e.exercise.nameSnapshot), [
          'Sentadillas',
          'Plancha',
        ]);

        final squats = workout.exercises[0];
        expect(squats.exercise.sideMode, SideMode.eachLeg);
        expect(squats.sets.map((s) => s.setNumber), [1, 2, 3]);
        expect(
          squats.sets.every(
            (s) =>
                s.status == SetStatus.pending &&
                s.actualWeightKg == 55 &&
                s.actualReps == 5,
          ),
          isTrue,
        );

        final plank = workout.exercises[1];
        expect(plank.sets, hasLength(2));
        expect(plank.sets.first.actualDurationSeconds, 45);
        expect(plank.sets.first.actualReps, isNull);
      },
    );

    test('el número secuencial aumenta con cada sesión', () async {
      final first = await workouts.startFromRoutine(routineId);
      final second = await workouts.startFromRoutine(routineId);
      final third = await workouts.startFromRoutine(routineId);

      expect(
        [
          first.workout.sequenceNumber,
          second.workout.sequenceNumber,
          third.workout.sequenceNumber,
        ],
        [1, 2, 3],
      );
    });

    test('no se puede iniciar una rutina sin ejercicios', () async {
      final empty = await routines.createRoutine('Vacía');

      await expectLater(
        workouts.startFromRoutine(empty.id),
        throwsA(isA<ValidationException>()),
      );
      expect(await workouts.getSummaries(), isEmpty);
    });
  });

  group('independencia entre rutina y sesión', () {
    test('editar la rutina después no modifica la sesión ya creada', () async {
      final started = await workouts.startFromRoutine(routineId);
      final routine = (await routines.getAll()).single;

      await routines.renameRoutine(routineId, 'Otro nombre');
      await routines.updateExercise(
        routine.exercises.first.copyWith(name: 'Prensa', targetSets: 5),
      );
      await routines.deleteExercise(routine.exercises.last.id!);

      final saved = await reload(started);
      expect(saved.workout.routineNameSnapshot, 'Piernas');
      expect(saved.exercises.map((e) => e.exercise.nameSnapshot), [
        'Sentadillas',
        'Plancha',
      ]);
      expect(saved.exercises.map((e) => e.sets.length), [3, 2]);
    });

    test('eliminar la rutina conserva la sesión', () async {
      final started = await workouts.startFromRoutine(routineId);

      await routines.deleteRoutine(routineId);

      final saved = await reload(started);
      expect(saved.workout.routineId, isNull);
      expect(saved.workout.routineNameSnapshot, 'Piernas');
      expect(saved.exercises, hasLength(2));
      expect(
        saved.exercises.every((e) => e.exercise.routineExerciseId == null),
        isTrue,
      );
    });

    test('dos sesiones de la misma rutina son independientes', () async {
      final first = await workouts.startFromRoutine(routineId);
      final second = await workouts.startFromRoutine(routineId);

      final set = first.exercises.first.sets.first;
      await workouts.updateSet(
        set.copyWith(status: SetStatus.completed, actualWeightKg: () => 80),
      );

      final untouched = await reload(second);
      final other = untouched.exercises.first.sets.first;
      expect(other.status, SetStatus.pending);
      expect(other.actualWeightKg, 55);
    });
  });

  group('guardado de series', () {
    test('los cambios se guardan y se recuperan al volver a leer', () async {
      final workout = await workouts.startFromRoutine(routineId);
      final set = workout.exercises.first.sets.first;
      now = DateTime(2026, 12, 6, 11);

      await workouts.updateSet(
        set.copyWith(
          status: SetStatus.completed,
          actualWeightKg: () => 60,
          actualReps: () => 4,
        ),
      );

      final saved = await reload(workout);
      final first = saved.exercises.first.sets.first;
      expect(first.status, SetStatus.completed);
      expect(first.actualWeightKg, 60);
      expect(first.actualReps, 4);

      final second = saved.exercises.first.sets[1];
      expect(second.status, SetStatus.pending);
      expect(second.actualWeightKg, 55);
      expect(saved.workout.lastModifiedAt, now);
    });

    test('rechaza valores negativos', () async {
      final workout = await workouts.startFromRoutine(routineId);
      final set = workout.exercises.first.sets.first;

      await expectLater(
        workouts.updateSet(set.copyWith(actualReps: () => -1)),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        workouts.updateSet(set.copyWith(actualWeightKg: () => -2.5)),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('estado completo / incompleto', () {
    test('una sesión recién iniciada está incompleta', () async {
      final workout = await workouts.startFromRoutine(routineId);

      expect(workout.isComplete, isFalse);
    });

    test('con series pendientes sigue incompleta aunque haya hechas', () async {
      final workout = await workouts.startFromRoutine(routineId);
      await workouts.updateSet(
        workout.exercises.first.sets.first.copyWith(
          status: SetStatus.completed,
        ),
      );

      expect((await reload(workout)).isComplete, isFalse);
    });

    test('está completa sin pendientes y con al menos una hecha', () async {
      final workout = await workouts.startFromRoutine(routineId);
      await markAll(workout, SetStatus.completed);

      expect((await reload(workout)).isComplete, isTrue);
    });

    test('si todo se omite no cuenta como completa', () async {
      final workout = await workouts.startFromRoutine(routineId);
      for (final exercise in workout.exercises) {
        await workouts.skipExercise(exercise.id);
      }

      final saved = await reload(workout);
      expect(saved.pendingSets, 0);
      expect(saved.isComplete, isFalse);
    });

    test('hechas y omitidas, sin pendientes, es completa', () async {
      final workout = await workouts.startFromRoutine(routineId);
      for (final set in workout.exercises.first.sets) {
        await workouts.updateSet(set.copyWith(status: SetStatus.completed));
      }
      await workouts.skipExercise(workout.exercises.last.id);

      expect((await reload(workout)).isComplete, isTrue);
    });
  });

  group('omitir ejercicios', () {
    test('omitir conserva las series ya realizadas', () async {
      final workout = await workouts.startFromRoutine(routineId);
      final squats = workout.exercises.first;
      await workouts.updateSet(
        squats.sets.first.copyWith(status: SetStatus.completed),
      );

      await workouts.skipExercise(squats.id);

      final saved = (await reload(workout)).exercises.first;
      expect(saved.sets.map((s) => s.status), [
        SetStatus.completed,
        SetStatus.skipped,
        SetStatus.skipped,
      ]);
    });

    test('reabrir devuelve las omitidas a pendientes', () async {
      final workout = await workouts.startFromRoutine(routineId);
      final squats = workout.exercises.first;
      await workouts.updateSet(
        squats.sets.first.copyWith(status: SetStatus.completed),
      );
      await workouts.skipExercise(squats.id);

      await workouts.reopenExercise(squats.id);

      final saved = (await reload(workout)).exercises.first;
      expect(saved.sets.map((s) => s.status), [
        SetStatus.completed,
        SetStatus.pending,
        SetStatus.pending,
      ]);
    });
  });

  group('series variables', () {
    test('agregar una serie copia los valores de la última', () async {
      final workout = await workouts.startFromRoutine(routineId);
      final squats = workout.exercises.first;
      await workouts.updateSet(
        squats.sets.last.copyWith(actualWeightKg: () => 60),
      );

      final added = await workouts.addSet(squats.id);

      expect(added.setNumber, 4);
      expect(added.actualWeightKg, 60);
      expect(added.actualReps, 5);
      expect(added.status, SetStatus.pending);
      expect((await reload(workout)).exercises.first.sets, hasLength(4));
    });

    test('quitar una serie renumera las restantes', () async {
      final workout = await workouts.startFromRoutine(routineId);
      final squats = workout.exercises.first;

      await workouts.removeSet(squats.sets[1].id!);

      final saved = (await reload(workout)).exercises.first;
      expect(saved.sets.map((s) => s.setNumber), [1, 2]);
      expect(saved.sets.map((s) => s.id), [
        squats.sets[0].id,
        squats.sets[2].id,
      ]);
    });

    test('no se puede quitar la última serie de un ejercicio', () async {
      final workout = await workouts.startFromRoutine(routineId);
      final plank = workout.exercises.last;
      await workouts.removeSet(plank.sets.first.id!);

      await expectLater(
        workouts.removeSet(plank.sets.last.id!),
        throwsA(isA<ValidationException>()),
      );
      expect((await reload(workout)).exercises.last.sets, hasLength(1));
    });
  });

  group('reordenar ejercicios de la sesión', () {
    test('cambia el orden de la sesión pero no el de la rutina', () async {
      final workout = await workouts.startFromRoutine(routineId);
      final ids = workout.exercises.map((e) => e.id).toList();

      await workouts.reorderExercises(workout.id, ids.reversed.toList());

      final saved = await reload(workout);
      expect(saved.exercises.map((e) => e.exercise.nameSnapshot), [
        'Plancha',
        'Sentadillas',
      ]);
      expect(saved.exercises.map((e) => e.exercise.position), [0, 1]);

      final routine = (await routines.getAll()).single;
      expect(routine.exercises.map((e) => e.name), ['Sentadillas', 'Plancha']);
    });

    test('no afecta a otras sesiones de la misma rutina', () async {
      final first = await workouts.startFromRoutine(routineId);
      final second = await workouts.startFromRoutine(routineId);

      await workouts.reorderExercises(
        first.id,
        first.exercises.map((e) => e.id).toList().reversed.toList(),
      );

      final untouched = await reload(second);
      expect(untouched.exercises.map((e) => e.exercise.nameSnapshot), [
        'Sentadillas',
        'Plancha',
      ]);
    });

    test('rechaza un orden que no coincide con los ejercicios', () async {
      final workout = await workouts.startFromRoutine(routineId);
      final firstId = workout.exercises.first.id;

      await expectLater(
        workouts.reorderExercises(workout.id, [firstId]),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        workouts.reorderExercises(workout.id, [firstId, firstId]),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('resúmenes', () {
    test(
      'cuentan series, ordenan por más reciente y detectan incompletas',
      () async {
        final older = await workouts.startFromRoutine(routineId);
        now = DateTime(2026, 12, 6, 12);
        final newer = await workouts.startFromRoutine(routineId);
        await markAll(newer, SetStatus.completed);

        final summaries = await workouts.getSummaries();
        expect(summaries.map((s) => s.workout.id), [newer.id, older.id]);

        expect(summaries.first.totalSets, 5);
        expect(summaries.first.completedSets, 5);
        expect(summaries.first.isComplete, isTrue);

        expect(summaries.last.pendingSets, 5);
        expect(summaries.last.isComplete, isFalse);

        final incomplete = await workouts.getIncompleteSummaries();
        expect(incomplete.map((s) => s.workout.id), [older.id]);
      },
    );
  });
}
