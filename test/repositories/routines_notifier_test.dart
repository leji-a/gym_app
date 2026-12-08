import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/app_constants.dart';
import 'package:gym_app/core/validation_exception.dart';
import 'package:gym_app/database/app_database.dart';
import 'package:gym_app/models/routine_with_exercises.dart';
import 'package:gym_app/providers/database_provider.dart';
import 'package:gym_app/providers/routine_providers.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late ProviderContainer container;

  setUp(() async {
    db = await AppDatabase.open(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<RoutinesNotifier> readyNotifier() async {
    await container.read(routinesProvider.future);
    return container.read(routinesProvider.notifier);
  }

  // Lo que se ve en pantalla.
  List<RoutineWithExercises> current() {
    return container.read(routinesProvider).requireValue;
  }

  // Lo que realmente está guardado en la base.
  Future<List<RoutineWithExercises>> persisted() {
    return container.read(routineRepositoryProvider).getAll();
  }

  List<String> names(List<RoutineWithExercises> routines) {
    return routines.single.exercises.map((e) => e.name).toList();
  }

  test('carga las rutinas ya guardadas', () async {
    await container.read(routineRepositoryProvider).createRoutine('Piernas');

    final loaded = await container.read(routinesProvider.future);

    expect(loaded.single.routine.name, 'Piernas');
  });

  test('crear una rutina la agrega al estado y a la base', () async {
    final notifier = await readyNotifier();

    final id = await notifier.createRoutine('  Espalda ');

    expect(current().single.routine.name, 'Espalda');
    expect(current().single.id, id);
    expect((await persisted()).single.routine.name, 'Espalda');
  });

  test('renombrar una rutina actualiza el estado y la base', () async {
    final notifier = await readyNotifier();
    final id = await notifier.createRoutine('Piernas');

    await notifier.renameRoutine(id, 'Piernas pesadas');

    expect(current().single.routine.name, 'Piernas pesadas');
    expect((await persisted()).single.routine.name, 'Piernas pesadas');
  });

  test('agregar un ejercicio lo suma al final con su identificador', () async {
    final notifier = await readyNotifier();
    final routineId = await notifier.createRoutine('Piernas');

    final first = await notifier.addExercise(routineId, 'Sentadillas');
    await notifier.addExercise(routineId, 'Búlgaras');

    expect(first.id, isNotNull);
    expect(names(current()), ['Sentadillas', 'Búlgaras']);
    expect(names(await persisted()), ['Sentadillas', 'Búlgaras']);
  });

  test(
    'modificar un ejercicio cambia la pantalla al instante y se guarda',
    () async {
      final notifier = await readyNotifier();
      final routineId = await notifier.createRoutine('Piernas');
      final exercise = await notifier.addExercise(routineId, 'Sentadillas');

      final saving = notifier.updateExercise(
        exercise.copyWith(targetSets: 5, targetWeightKg: () => 57.5),
      );

      // El estado cambia antes de terminar de guardar...
      expect(current().single.exercises.single.targetSets, 5);

      await saving;

      // ...y el cambio queda en la base de datos.
      final saved = (await persisted()).single.exercises.single;
      expect(saved.targetSets, 5);
      expect(saved.targetWeightKg, 57.5);
    },
  );

  test(
    'si el guardado falla, el estado vuelve a lo que hay en la base',
    () async {
      final notifier = await readyNotifier();
      final routineId = await notifier.createRoutine('Piernas');
      final exercise = await notifier.addExercise(routineId, 'Sentadillas');

      await expectLater(
        notifier.updateExercise(exercise.copyWith(targetSets: 0)),
        throwsA(isA<ValidationException>()),
      );

      expect(current().single.exercises.single.targetSets, defaultTargetSets);
      expect(
        (await persisted()).single.exercises.single.targetSets,
        defaultTargetSets,
      );
    },
  );

  test('mover un ejercicio reordena el estado y la base', () async {
    final notifier = await readyNotifier();
    final routineId = await notifier.createRoutine('Piernas');
    await notifier.addExercise(routineId, 'A');
    await notifier.addExercise(routineId, 'B');
    await notifier.addExercise(routineId, 'C');

    await notifier.moveExercise(routineId, 0, 2);

    expect(names(current()), ['B', 'C', 'A']);
    expect(names(await persisted()), ['B', 'C', 'A']);
    expect(current().single.exercises.map((e) => e.position).toList(), [
      0,
      1,
      2,
    ]);
  });

  test('eliminar un ejercicio actualiza el estado y la base', () async {
    final notifier = await readyNotifier();
    final routineId = await notifier.createRoutine('Piernas');
    await notifier.addExercise(routineId, 'A');
    final b = await notifier.addExercise(routineId, 'B');
    await notifier.addExercise(routineId, 'C');

    await notifier.deleteExercise(routineId, b.id!);

    expect(names(current()), ['A', 'C']);
    expect(names(await persisted()), ['A', 'C']);
    expect(current().single.exercises.map((e) => e.position).toList(), [0, 1]);
  });

  test('eliminar una rutina la quita del estado y de la base', () async {
    final notifier = await readyNotifier();
    final keep = await notifier.createRoutine('Espalda');
    final remove = await notifier.createRoutine('Piernas');

    await notifier.deleteRoutine(remove);

    expect(current().single.id, keep);
    expect((await persisted()).single.id, keep);
  });
}
