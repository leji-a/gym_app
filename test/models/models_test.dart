import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/routine.dart';
import 'package:gym_app/models/routine_exercise.dart';
import 'package:gym_app/models/workout.dart';
import 'package:gym_app/models/workout_exercise.dart';
import 'package:gym_app/models/workout_set.dart';

void main() {
  final created = DateTime.fromMillisecondsSinceEpoch(1000);
  final updated = DateTime.fromMillisecondsSinceEpoch(2000);

  group('Routine', () {
    test('ida y vuelta a mapa conserva los datos', () {
      final routine = Routine(
        id: 3,
        name: 'Piernas',
        createdAt: created,
        updatedAt: updated,
        position: 2,
      );

      final copy = Routine.fromMap(routine.toMap());

      expect(copy.id, 3);
      expect(copy.name, 'Piernas');
      expect(copy.createdAt, created);
      expect(copy.updatedAt, updated);
      expect(copy.position, 2);
    });

    test('no incluye el id mientras no fue asignado', () {
      final routine = Routine(
        name: 'Piernas',
        createdAt: created,
        updatedAt: updated,
        position: 0,
      );

      expect(routine.toMap().containsKey('id'), isFalse);
    });
  });

  group('RoutineExercise', () {
    test('ida y vuelta a mapa conserva todos los campos', () {
      const exercise = RoutineExercise(
        id: 5,
        routineId: 3,
        name: 'Peso muerto mancuerna',
        position: 4,
        measurementType: MeasurementType.reps,
        targetSets: 4,
        targetReps: 8,
        targetWeightKg: 17.5,
        weightMode: WeightMode.perHand,
        sideMode: SideMode.eachHand,
        notes: 'cada mano',
      );

      final copy = RoutineExercise.fromMap(exercise.toMap());

      expect(copy.id, 5);
      expect(copy.routineId, 3);
      expect(copy.name, 'Peso muerto mancuerna');
      expect(copy.position, 4);
      expect(copy.measurementType, MeasurementType.reps);
      expect(copy.targetSets, 4);
      expect(copy.targetReps, 8);
      expect(copy.targetDurationSeconds, isNull);
      expect(copy.targetWeightKg, 17.5);
      expect(copy.weightMode, WeightMode.perHand);
      expect(copy.sideMode, SideMode.eachHand);
      expect(copy.notes, 'cada mano');
    });

    test('un ejercicio por tiempo y sin peso conserva los nulos', () {
      const exercise = RoutineExercise(
        routineId: 1,
        name: 'Plancha lateral',
        position: 0,
        measurementType: MeasurementType.duration,
        targetSets: 4,
        targetDurationSeconds: 20,
        sideMode: SideMode.eachSide,
      );

      final copy = RoutineExercise.fromMap(exercise.toMap());

      expect(copy.measurementType, MeasurementType.duration);
      expect(copy.targetDurationSeconds, 20);
      expect(copy.targetReps, isNull);
      expect(copy.targetWeightKg, isNull);
      expect(copy.weightMode, WeightMode.total);
      expect(copy.notes, isNull);
    });
  });

  group('Workout', () {
    test('ida y vuelta a mapa conserva los datos', () {
      final workout = Workout(
        id: 1,
        routineId: 3,
        routineNameSnapshot: 'Piernas',
        sequenceNumber: 113,
        startedAt: created,
        lastModifiedAt: updated,
      );

      final copy = Workout.fromMap(workout.toMap());

      expect(copy.routineId, 3);
      expect(copy.routineNameSnapshot, 'Piernas');
      expect(copy.sequenceNumber, 113);
      expect(copy.startedAt, created);
      expect(copy.lastModifiedAt, updated);
    });

    test('admite una sesión sin rutina de origen', () {
      final workout = Workout(
        routineNameSnapshot: 'Piernas',
        sequenceNumber: 1,
        startedAt: created,
        lastModifiedAt: created,
      );

      final copy = Workout.fromMap(workout.toMap());

      expect(copy.routineId, isNull);
    });
  });

  group('WorkoutExercise', () {
    test('ida y vuelta a mapa conserva todos los campos', () {
      const exercise = WorkoutExercise(
        id: 9,
        workoutId: 1,
        routineExerciseId: 5,
        nameSnapshot: 'Sentadillas barra',
        position: 2,
        measurementType: MeasurementType.reps,
        targetSets: 4,
        targetReps: 6,
        targetWeightKg: 55,
        notesSnapshot: 'pausa abajo',
      );

      final copy = WorkoutExercise.fromMap(exercise.toMap());

      expect(copy.workoutId, 1);
      expect(copy.routineExerciseId, 5);
      expect(copy.nameSnapshot, 'Sentadillas barra');
      expect(copy.position, 2);
      expect(copy.targetSets, 4);
      expect(copy.targetReps, 6);
      expect(copy.targetWeightKg, 55.0);
      expect(copy.notesSnapshot, 'pausa abajo');
    });

    test('guarda el nombre normalizado calculado desde el nombre', () {
      const exercise = WorkoutExercise(
        workoutId: 1,
        nameSnapshot: '  Press   BANCA ',
        position: 0,
        measurementType: MeasurementType.reps,
        targetSets: 3,
      );

      expect(exercise.nameNormalized, 'press banca');
      expect(exercise.toMap()['name_normalized'], 'press banca');
    });
  });

  group('WorkoutSet', () {
    test('ida y vuelta a mapa conserva los datos y el estado', () {
      const workoutSet = WorkoutSet(
        id: 11,
        workoutExerciseId: 9,
        setNumber: 2,
        status: SetStatus.completed,
        actualWeightKg: 57.5,
        actualReps: 5,
      );

      final copy = WorkoutSet.fromMap(workoutSet.toMap());

      expect(copy.workoutExerciseId, 9);
      expect(copy.setNumber, 2);
      expect(copy.status, SetStatus.completed);
      expect(copy.actualWeightKg, 57.5);
      expect(copy.actualReps, 5);
      expect(copy.actualDurationSeconds, isNull);
    });
  });

  group('enums', () {
    test('cada valor se guarda y se lee como el mismo enum', () {
      for (final v in MeasurementType.values) {
        expect(MeasurementType.fromDb(v.dbValue), v);
      }
      for (final v in WeightMode.values) {
        expect(WeightMode.fromDb(v.dbValue), v);
      }
      for (final v in SideMode.values) {
        expect(SideMode.fromDb(v.dbValue), v);
      }
      for (final v in SetStatus.values) {
        expect(SetStatus.fromDb(v.dbValue), v);
      }
    });

    test('un valor desconocido lanza FormatException', () {
      expect(() => MeasurementType.fromDb('otro'), throwsFormatException);
      expect(() => WeightMode.fromDb('otro'), throwsFormatException);
      expect(() => SideMode.fromDb('otro'), throwsFormatException);
      expect(() => SetStatus.fromDb('otro'), throwsFormatException);
    });

    test('los valores guardados no se repiten dentro de cada enum', () {
      expect(
        MeasurementType.values.map((e) => e.dbValue).toSet().length,
        MeasurementType.values.length,
      );
      expect(
        WeightMode.values.map((e) => e.dbValue).toSet().length,
        WeightMode.values.length,
      );
      expect(
        SideMode.values.map((e) => e.dbValue).toSet().length,
        SideMode.values.length,
      );
      expect(
        SetStatus.values.map((e) => e.dbValue).toSet().length,
        SetStatus.values.length,
      );
    });
  });
}
