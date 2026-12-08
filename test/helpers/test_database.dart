import 'package:gym_app/database/migrations.dart';
import 'package:gym_app/models/enums.dart';
import 'package:gym_app/repositories/routine_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Abre una base de datos en memoria con el esquema real de la app.
Future<Database> openTestDatabase() async {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      singleInstance: false,
      version: appMigrations.last.version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) {
        return runMigrations(db, appMigrations, from: 0, to: version);
      },
    ),
  );
}

/// Crea la rutina "Piernas" con dos ejercicios y devuelve su id:
/// - Sentadillas: 3 × 5 rep, 55 kg, cada pierna.
/// - Plancha: 2 × 45 s.
Future<int> createRoutineWithExercises(RoutineRepository routines) async {
  final routine = await routines.createRoutine('Piernas');

  final squats = await routines.addExercise(routine.id, 'Sentadillas');
  await routines.updateExercise(
    squats.copyWith(
      targetSets: 3,
      targetReps: () => 5,
      targetWeightKg: () => 55,
      sideMode: SideMode.eachLeg,
    ),
  );

  final plank = await routines.addExercise(routine.id, 'Plancha');
  await routines.updateExercise(
    plank.copyWith(
      measurementType: MeasurementType.duration,
      targetSets: 2,
      targetReps: () => null,
      targetDurationSeconds: () => 45,
    ),
  );

  return routine.id;
}
