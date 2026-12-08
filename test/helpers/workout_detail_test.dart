import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/models/workout_exercise.dart';
import 'package:gym_app/models/workout_exercise_detail.dart';
import 'package:gym_app/models/workout_set.dart';

WorkoutSet set(int id, int exerciseId, int number, SetStatus status) {
  return WorkoutSet(
    id: id,
    workoutExerciseId: exerciseId,
    setNumber: number,
    status: status,
    actualReps: 10,
  );
}

WorkoutExerciseDetail exercise(int id, String name, List<WorkoutSet> sets) {
  return WorkoutExerciseDetail(
    exercise: WorkoutExercise(
      id: id,
      workoutId: 1,
      nameSnapshot: name,
      position: id - 1,
      measurementType: MeasurementType.reps,
      targetSets: sets.length,
      targetReps: 10,
    ),
    sets: sets,
  );
}

WorkoutDetail workout(List<WorkoutExerciseDetail> exercises) {
  return WorkoutDetail(
    workout: Workout(
      id: 1,
      routineNameSnapshot: 'Rutina',
      sequenceNumber: 1,
      startedAt: DateTime(2026),
      lastModifiedAt: DateTime(2026),
    ),
    exercises: exercises,
  );
}

void main() {
  const done = SetStatus.completed;
  const pending = SetStatus.pending;
  const skipped = SetStatus.skipped;

  group('WorkoutExerciseDetail', () {
    test('cuenta series por estado', () {
      final detail = exercise(1, 'A', [
        set(1, 1, 1, done),
        set(2, 1, 2, pending),
        set(3, 1, 3, skipped),
      ]);

      expect(detail.completedCount, 1);
      expect(detail.pendingCount, 1);
      expect(detail.skippedCount, 1);
    });

    test('isSkipped solo si todas están omitidas; isDone exige una hecha', () {
      final allSkipped = exercise(1, 'A', [
        set(1, 1, 1, skipped),
        set(2, 1, 2, skipped),
      ]);
      final mixed = exercise(2, 'B', [
        set(3, 2, 1, done),
        set(4, 2, 2, skipped),
      ]);

      expect(allSkipped.isSkipped, isTrue);
      expect(allSkipped.isDone, isFalse);
      expect(mixed.isSkipped, isFalse);
      expect(mixed.isDone, isTrue);
    });
  });

  group('WorkoutDetail', () {
    test('isComplete: sin pendientes y con al menos una hecha', () {
      final complete = workout([
        exercise(1, 'A', [set(1, 1, 1, done), set(2, 1, 2, skipped)]),
      ]);
      final withPending = workout([
        exercise(1, 'A', [set(1, 1, 1, done), set(2, 1, 2, pending)]),
      ]);
      final allSkipped = workout([
        exercise(1, 'A', [set(1, 1, 1, skipped)]),
      ]);

      expect(complete.isComplete, isTrue);
      expect(withPending.isComplete, isFalse);
      expect(allSkipped.isComplete, isFalse);
    });

    test('nextPending devuelve la primera pendiente de la sesión', () {
      final detail = workout([
        exercise(1, 'A', [set(1, 1, 1, done), set(2, 1, 2, skipped)]),
        exercise(2, 'B', [set(3, 2, 1, pending), set(4, 2, 2, pending)]),
      ]);

      final next = detail.nextPending!;
      expect(next.exercise.id, 2);
      expect(next.set.id, 3);
    });

    test('nextPending es null si no queda nada pendiente', () {
      final detail = workout([
        exercise(1, 'A', [set(1, 1, 1, done)]),
      ]);

      expect(detail.nextPending, isNull);
    });

    test(
      'nextPendingAfter avanza hacia adelante, pasando al otro ejercicio',
      () {
        final detail = workout([
          exercise(1, 'A', [set(1, 1, 1, done), set(2, 1, 2, pending)]),
          exercise(2, 'B', [set(3, 2, 1, pending)]),
        ]);

        expect(detail.nextPendingAfter(1)!.set.id, 2);
        expect(detail.nextPendingAfter(2)!.set.id, 3);
      },
    );

    test('nextPendingAfter vuelve al principio si adelante no queda nada', () {
      final detail = workout([
        exercise(1, 'A', [set(1, 1, 1, pending), set(2, 1, 2, done)]),
        exercise(2, 'B', [set(3, 2, 1, done)]),
      ]);

      final next = detail.nextPendingAfter(3)!;
      expect(next.set.id, 1);
      expect(detail.nextPendingAfter(1)!.set.id, 1);
    });

    test('withSet reemplaza solo la serie indicada', () {
      final detail = workout([
        exercise(1, 'A', [set(1, 1, 1, pending), set(2, 1, 2, pending)]),
        exercise(2, 'B', [set(3, 2, 1, pending)]),
      ]);

      final changed = detail.withSet(set(2, 1, 2, done));

      expect(changed.findSet(2)!.status, done);
      expect(changed.findSet(1)!.status, pending);
      expect(changed.findSet(3)!.status, pending);
      expect(detail.findSet(2)!.status, pending);
    });

    test('withExerciseMoved reordena y renumera las posiciones', () {
      final detail = workout([
        exercise(1, 'A', [set(1, 1, 1, pending)]),
        exercise(2, 'B', [set(2, 2, 1, pending)]),
        exercise(3, 'C', [set(3, 3, 1, pending)]),
      ]);

      final moved = detail.withExerciseMoved(0, 2);

      expect(moved.exercises.map((e) => e.exercise.nameSnapshot), [
        'B',
        'C',
        'A',
      ]);
      expect(moved.exercises.map((e) => e.exercise.position), [0, 1, 2]);
    });

    test('withExerciseMoved sin cambios devuelve la misma instancia', () {
      final detail = workout([
        exercise(1, 'A', [set(1, 1, 1, pending)]),
        exercise(2, 'B', [set(2, 2, 1, pending)]),
      ]);

      expect(identical(detail.withExerciseMoved(1, 1), detail), isTrue);
      expect(identical(detail.withExerciseMoved(0, 5), detail), isTrue);
    });
  });
}
