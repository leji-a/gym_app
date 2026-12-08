import 'package:sqflite/sqflite.dart';

/// Un paso numerado del esquema: lleva la base de la versión N-1 a la N.
///
/// Regla de oro: una migración publicada NUNCA se modifica. Los cambios
/// futuros se agregan como una migración nueva al final de [appMigrations].
class Migration {
  const Migration(this.version, this.statements);

  final int version;

  /// Sentencias SQL, una por elemento (sqflite ejecuta una por llamada).
  final List<String> statements;
}

/// Versión 1: esquema inicial.
const Migration migrationV1 = Migration(1, [
  '''
CREATE TABLE routines (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL CHECK (length(trim(name)) > 0),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  position INTEGER NOT NULL
)
''',
  '''
CREATE TABLE routine_exercises (
  id INTEGER PRIMARY KEY,
  routine_id INTEGER NOT NULL REFERENCES routines(id) ON DELETE CASCADE,
  name TEXT NOT NULL CHECK (length(trim(name)) > 0),
  position INTEGER NOT NULL,
  measurement_type TEXT NOT NULL
    CHECK (measurement_type IN ('reps', 'duration')),
  target_sets INTEGER NOT NULL CHECK (target_sets > 0),
  target_reps INTEGER CHECK (target_reps IS NULL OR target_reps >= 0),
  target_duration_seconds INTEGER
    CHECK (target_duration_seconds IS NULL OR target_duration_seconds >= 0),
  target_weight_kg REAL
    CHECK (target_weight_kg IS NULL OR target_weight_kg >= 0),
  weight_mode TEXT NOT NULL DEFAULT 'total'
    CHECK (weight_mode IN ('total', 'per_hand', 'per_side')),
  side_mode TEXT NOT NULL DEFAULT 'none'
    CHECK (side_mode IN ('none', 'each_side', 'each_leg', 'each_hand')),
  notes TEXT
)
''',
  '''
CREATE TABLE workouts (
  id INTEGER PRIMARY KEY,
  routine_id INTEGER REFERENCES routines(id) ON DELETE SET NULL,
  routine_name_snapshot TEXT NOT NULL,
  sequence_number INTEGER NOT NULL UNIQUE CHECK (sequence_number > 0),
  started_at INTEGER NOT NULL,
  last_modified_at INTEGER NOT NULL
)
''',
  '''
CREATE TABLE workout_exercises (
  id INTEGER PRIMARY KEY,
  workout_id INTEGER NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
  routine_exercise_id INTEGER
    REFERENCES routine_exercises(id) ON DELETE SET NULL,
  name_snapshot TEXT NOT NULL,
  name_normalized TEXT NOT NULL,
  position INTEGER NOT NULL,
  measurement_type_snapshot TEXT NOT NULL
    CHECK (measurement_type_snapshot IN ('reps', 'duration')),
  target_sets INTEGER NOT NULL CHECK (target_sets > 0),
  target_reps INTEGER CHECK (target_reps IS NULL OR target_reps >= 0),
  target_duration_seconds INTEGER
    CHECK (target_duration_seconds IS NULL OR target_duration_seconds >= 0),
  target_weight_kg REAL
    CHECK (target_weight_kg IS NULL OR target_weight_kg >= 0),
  weight_mode TEXT NOT NULL DEFAULT 'total'
    CHECK (weight_mode IN ('total', 'per_hand', 'per_side')),
  side_mode TEXT NOT NULL DEFAULT 'none'
    CHECK (side_mode IN ('none', 'each_side', 'each_leg', 'each_hand')),
  notes_snapshot TEXT
)
''',
  '''
CREATE TABLE workout_sets (
  id INTEGER PRIMARY KEY,
  workout_exercise_id INTEGER NOT NULL
    REFERENCES workout_exercises(id) ON DELETE CASCADE,
  set_number INTEGER NOT NULL CHECK (set_number > 0),
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'completed', 'skipped')),
  actual_weight_kg REAL
    CHECK (actual_weight_kg IS NULL OR actual_weight_kg >= 0),
  actual_reps INTEGER CHECK (actual_reps IS NULL OR actual_reps >= 0),
  actual_duration_seconds INTEGER
    CHECK (actual_duration_seconds IS NULL OR actual_duration_seconds >= 0),
  UNIQUE (workout_exercise_id, set_number)
)
''',
  'CREATE INDEX idx_routines_position ON routines(position)',
  '''
CREATE INDEX idx_routine_exercises_routine_position
  ON routine_exercises(routine_id, position)
''',
  'CREATE INDEX idx_workouts_started_at ON workouts(started_at)',
  'CREATE INDEX idx_workouts_routine_id ON workouts(routine_id)',
  '''
CREATE INDEX idx_workout_exercises_workout_position
  ON workout_exercises(workout_id, position)
''',
  '''
CREATE INDEX idx_workout_exercises_name
  ON workout_exercises(name_normalized)
''',
  '''
CREATE INDEX idx_workout_exercises_routine_exercise
  ON workout_exercises(routine_exercise_id)
''',
]);

/// Todas las migraciones de la aplicación, en orden y sin saltos.
const List<Migration> appMigrations = [migrationV1];

/// Aplica las migraciones con versión mayor que [from] y hasta [to].
Future<void> runMigrations(
  DatabaseExecutor db,
  List<Migration> migrations, {
  required int from,
  required int to,
}) async {
  for (final migration in migrations) {
    if (migration.version <= from || migration.version > to) continue;
    for (final statement in migration.statements) {
      await db.execute(statement);
    }
  }
}
