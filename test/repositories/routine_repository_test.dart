import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/app_constants.dart';
import 'package:gym_app/core/validation_exception.dart';
import 'package:gym_app/database/app_database.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/repositories/routine_repository.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late RoutineRepository repository;
  var clockNow = DateTime(2026, 12, 5, 10);

  setUp(() async {
    clockNow = DateTime(2026, 12, 5, 10);
    db = await AppDatabase.open(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    repository = RoutineRepository(db, clock: () => clockNow);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'crea rutinas con posiciones consecutivas y las devuelve en orden',
    () async {
      await repository.createRoutine('Piernas');
      await repository.createRoutine('Espalda');

      final all = await repository.getAll();

      expect(all.map((r) => r.routine.name).toList(), ['Piernas', 'Espalda']);
      expect(all.map((r) => r.routine.position).toList(), [0, 1]);
      expect(all.every((r) => r.routine.id != null), isTrue);
    },
  );

  test('rechaza crear una rutina sin nombre', () async {
    await expectLater(
      repository.createRoutine('   '),
      throwsA(isA<ValidationException>()),
    );

    expect(await repository.getAll(), isEmpty);
  });

  test('renombrar actualiza el nombre y la fecha de modificación', () async {
    final created = await repository.createRoutine('Piernas');
    clockNow = DateTime(2026, 12, 6);

    await repository.renameRoutine(created.id, '  Piernas pesadas ');

    final routine = (await repository.getAll()).single.routine;
    expect(routine.name, 'Piernas pesadas');
    expect(routine.updatedAt, DateTime(2026, 12, 6));
    expect(routine.createdAt, DateTime(2026, 12, 5, 10));
  });

  test('eliminar una rutina elimina sus ejercicios', () async {
    final created = await repository.createRoutine('Piernas');
    await repository.addExercise(created.id, 'Sentadillas');

    await repository.deleteRoutine(created.id);

    expect(await repository.getAll(), isEmpty);
    expect(await db.query('routine_exercises'), isEmpty);
  });

  test('un ejercicio nuevo se agrega al final con valores iniciales', () async {
    final created = await repository.createRoutine('Piernas');

    final first = await repository.addExercise(created.id, '  Sentadillas ');
    final second = await repository.addExercise(created.id, 'Búlgaras');

    expect(first.id, isNotNull);
    expect(first.name, 'Sentadillas');
    expect(first.position, 0);
    expect(second.position, 1);
    expect(first.measurementType, MeasurementType.reps);
    expect(first.targetSets, defaultTargetSets);
    expect(first.targetReps, defaultTargetReps);
    expect(first.targetWeightKg, isNull);
    expect(first.weightMode, WeightMode.total);
    expect(first.sideMode, SideMode.none);
  });

  test('rechaza agregar un ejercicio sin nombre', () async {
    final created = await repository.createRoutine('Piernas');

    await expectLater(
      repository.addExercise(created.id, '  '),
      throwsA(isA<ValidationException>()),
    );

    expect((await repository.getAll()).single.exercises, isEmpty);
  });

  test(
    'guardar un ejercicio persiste todos sus campos y no mueve su posición',
    () async {
      final created = await repository.createRoutine('Piernas');
      final exercise = await repository.addExercise(created.id, 'Sentadillas');

      await repository.updateExercise(
        exercise.copyWith(
          name: 'Sentadillas barra',
          position: 99,
          measurementType: MeasurementType.duration,
          targetSets: 5,
          targetReps: () => null,
          targetDurationSeconds: () => 45,
          targetWeightKg: () => 55.5,
          weightMode: WeightMode.perSide,
          sideMode: SideMode.eachLeg,
          notes: () => 'pausa abajo',
        ),
      );

      final saved = (await repository.getAll()).single.exercises.single;
      expect(saved.name, 'Sentadillas barra');
      expect(saved.position, 0);
      expect(saved.measurementType, MeasurementType.duration);
      expect(saved.targetSets, 5);
      expect(saved.targetReps, isNull);
      expect(saved.targetDurationSeconds, 45);
      expect(saved.targetWeightKg, 55.5);
      expect(saved.weightMode, WeightMode.perSide);
      expect(saved.sideMode, SideMode.eachLeg);
      expect(saved.notes, 'pausa abajo');

      // El peso se puede volver a dejar vacío.
      await repository.updateExercise(
        saved.copyWith(targetWeightKg: () => null),
      );
      final cleared = (await repository.getAll()).single.exercises.single;
      expect(cleared.targetWeightKg, isNull);
    },
  );

  test('rechaza valores inválidos y conserva los datos guardados', () async {
    final created = await repository.createRoutine('Piernas');
    final exercise = await repository.addExercise(created.id, 'Sentadillas');

    await expectLater(
      repository.updateExercise(exercise.copyWith(targetSets: 0)),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      repository.updateExercise(exercise.copyWith(name: '  ')),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      repository.updateExercise(exercise.copyWith(targetWeightKg: () => -1)),
      throwsA(isA<ValidationException>()),
    );

    final saved = (await repository.getAll()).single.exercises.single;
    expect(saved.name, 'Sentadillas');
    expect(saved.targetSets, defaultTargetSets);
    expect(saved.targetWeightKg, isNull);
  });

  test('eliminar un ejercicio deja las posiciones consecutivas', () async {
    final created = await repository.createRoutine('Piernas');
    await repository.addExercise(created.id, 'A');
    final b = await repository.addExercise(created.id, 'B');
    await repository.addExercise(created.id, 'C');

    await repository.deleteExercise(b.id!);

    final exercises = (await repository.getAll()).single.exercises;
    expect(exercises.map((e) => e.name).toList(), ['A', 'C']);
    expect(exercises.map((e) => e.position).toList(), [0, 1]);
  });

  test(
    'reordenar persiste el nuevo orden y conserva los datos de cada uno',
    () async {
      final created = await repository.createRoutine('Piernas');
      final a = await repository.addExercise(created.id, 'A');
      final b = await repository.addExercise(created.id, 'B');
      final c = await repository.addExercise(created.id, 'C');
      await repository.updateExercise(b.copyWith(targetSets: 7));

      await repository.reorderExercises(created.id, [c.id!, a.id!, b.id!]);

      final exercises = (await repository.getAll()).single.exercises;
      expect(exercises.map((e) => e.name).toList(), ['C', 'A', 'B']);
      expect(exercises.map((e) => e.position).toList(), [0, 1, 2]);
      expect(exercises.last.targetSets, 7);
    },
  );

  test(
    'rechaza un orden que no coincide con los ejercicios de la rutina',
    () async {
      final created = await repository.createRoutine('Piernas');
      final a = await repository.addExercise(created.id, 'A');
      final b = await repository.addExercise(created.id, 'B');
      await repository.addExercise(created.id, 'C');

      await expectLater(
        repository.reorderExercises(created.id, [a.id!, b.id!]),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        repository.reorderExercises(created.id, [a.id!, a.id!, b.id!]),
        throwsA(isA<ValidationException>()),
      );

      final exercises = (await repository.getAll()).single.exercises;
      expect(exercises.map((e) => e.name).toList(), ['A', 'B', 'C']);
    },
  );

  test('cada rutina recibe solo sus propios ejercicios', () async {
    final legs = await repository.createRoutine('Piernas');
    final back = await repository.createRoutine('Espalda');
    await repository.addExercise(legs.id, 'Sentadillas');
    await repository.addExercise(back.id, 'Remo');
    await repository.addExercise(legs.id, 'Búlgaras');

    final all = await repository.getAll();

    expect(all.first.exercises.map((e) => e.name).toList(), [
      'Sentadillas',
      'Búlgaras',
    ]);
    expect(all.last.exercises.map((e) => e.name).toList(), ['Remo']);
  });
}
