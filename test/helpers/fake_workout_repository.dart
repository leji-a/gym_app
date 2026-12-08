import 'package:gym_app/models/enums.dart';
import 'package:gym_app/models/workout.dart';
import 'package:gym_app/models/workout_detail.dart';
import 'package:gym_app/models/workout_exercise.dart';
import 'package:gym_app/models/workout_exercise_detail.dart';
import 'package:gym_app/models/workout_set.dart';
import 'package:gym_app/models/workout_summary.dart';
import 'package:gym_app/repositories/workout_repository.dart';

/// Ejercicio por repeticiones con una serie por cada estado indicado.
/// Los ids de las series son `id * 100 + número`.
WorkoutExerciseDetail buildExercise(
  int id,
  String name,
  List<SetStatus> statuses,
) {
  return WorkoutExerciseDetail(
    exercise: WorkoutExercise(
      id: id,
      workoutId: 1,
      nameSnapshot: name,
      position: id - 1,
      measurementType: MeasurementType.reps,
      targetSets: statuses.length,
      targetReps: 10,
    ),
    sets: [
      for (var i = 0; i < statuses.length; i++)
        WorkoutSet(
          id: id * 100 + i + 1,
          workoutExerciseId: id,
          setNumber: i + 1,
          status: statuses[i],
          actualReps: 10,
        ),
    ],
  );
}

WorkoutDetail buildWorkout(List<WorkoutExerciseDetail> exercises) {
  return WorkoutDetail(
    workout: Workout(
      id: 1,
      routineNameSnapshot: 'Rutina de prueba',
      sequenceNumber: 7,
      startedAt: DateTime(2026, 12, 6),
      lastModifiedAt: DateTime(2026, 12, 6),
    ),
    exercises: exercises,
  );
}

/// Repositorio en memoria con un único entrenamiento, para probar pantallas
/// sin base de datos. Aplica los cambios con las mismas funciones puras de
/// los modelos.
class FakeWorkoutRepository implements WorkoutRepository {
  FakeWorkoutRepository(this.detail);

  WorkoutDetail detail;

  WorkoutSummary get _summary {
    return WorkoutSummary(
      workout: detail.workout,
      totalSets: detail.totalSets,
      completedSets: detail.completedSets,
      skippedSets: detail.skippedSets,
    );
  }

  void _mapExercise(
    int exerciseId,
    WorkoutExerciseDetail Function(WorkoutExerciseDetail exercise) change,
  ) {
    detail = detail.copyWith(
      exercises: [
        for (final exercise in detail.exercises)
          if (exercise.id == exerciseId) change(exercise) else exercise,
      ],
    );
  }

  @override
  Future<WorkoutDetail?> getWorkout(int workoutId) async {
    return workoutId == detail.id ? detail : null;
  }

  @override
  Future<List<WorkoutSummary>> getSummaries() async => [_summary];

  int? deletedWorkoutId;

  @override
  Future<void> deleteWorkout(int workoutId) async {
    deletedWorkoutId = workoutId;
  }

  @override
  Future<List<WorkoutSummary>> getIncompleteSummaries() async {
    return detail.isComplete ? [] : [_summary];
  }

  @override
  Future<WorkoutDetail> startFromRoutine(int routineId) async {
    throw UnimplementedError();
  }

  @override
  Future<void> updateSet(WorkoutSet set) async {
    detail = detail.withSet(set);
  }

  @override
  Future<WorkoutSet> addSet(int workoutExerciseId) async {
    late WorkoutSet added;
    var maxId = 0;
    for (final exercise in detail.exercises) {
      for (final set in exercise.sets) {
        if (set.id! > maxId) maxId = set.id!;
      }
    }
    _mapExercise(workoutExerciseId, (exercise) {
      final last = exercise.sets.last;
      added = last.copyWith(
        id: maxId + 1,
        setNumber: last.setNumber + 1,
        status: SetStatus.pending,
      );
      return exercise.copyWith(sets: [...exercise.sets, added]);
    });
    return added;
  }

  @override
  Future<void> removeSet(int setId) async {
    for (final exercise in detail.exercises) {
      if (!exercise.sets.any((set) => set.id == setId)) continue;
      final remaining = [
        for (final set in exercise.sets)
          if (set.id != setId) set,
      ];
      _mapExercise(
        exercise.id,
        (e) => e.copyWith(
          sets: [
            for (var i = 0; i < remaining.length; i++)
              remaining[i].copyWith(setNumber: i + 1),
          ],
        ),
      );
    }
  }

  @override
  Future<void> skipExercise(int workoutExerciseId) async {
    _convert(workoutExerciseId, SetStatus.pending, SetStatus.skipped);
  }

  @override
  Future<void> reopenExercise(int workoutExerciseId) async {
    _convert(workoutExerciseId, SetStatus.skipped, SetStatus.pending);
  }

  void _convert(int exerciseId, SetStatus from, SetStatus to) {
    _mapExercise(
      exerciseId,
      (exercise) => exercise.copyWith(
        sets: [
          for (final set in exercise.sets)
            set.status == from ? set.copyWith(status: to) : set,
        ],
      ),
    );
  }

  @override
  Future<void> reorderExercises(int workoutId, List<int> orderedIds) async {
    final byId = {for (final e in detail.exercises) e.id: e};
    detail = detail.copyWith(
      exercises: [
        for (var i = 0; i < orderedIds.length; i++)
          byId[orderedIds[i]]!.copyWith(
            exercise: byId[orderedIds[i]]!.exercise.withPosition(i),
          ),
      ],
    );
  }

  @override
  Future<int> addExercise(int workoutId, String name) async {
    var maxId = 0;
    for (final exercise in detail.exercises) {
      if (exercise.id > maxId) maxId = exercise.id;
    }
    final id = maxId + 1;
    detail = detail.copyWith(
      exercises: [
        ...detail.exercises,
        WorkoutExerciseDetail(
          exercise: WorkoutExercise(
            id: id,
            workoutId: workoutId,
            nameSnapshot: name.trim(),
            position: detail.exercises.length,
            measurementType: MeasurementType.reps,
            targetSets: 1,
            targetReps: 10,
          ),
          sets: [
            WorkoutSet(
              id: id * 100 + 1,
              workoutExerciseId: id,
              setNumber: 1,
              actualReps: 10,
            ),
          ],
        ),
      ],
    );
    return id;
  }
}
