import 'package:gym_app/models/exercise_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dónde se guardan los ajustes de carga de ejercicios.
abstract interface class ExerciseSettingsStore {
  /// Lectura inmediata (los datos ya están cargados en memoria).
  ExerciseSettings load();

  Future<void> save(ExerciseSettings settings);
}

/// Almacén en memoria: valor por defecto de la app y base de las pruebas.
class MemoryExerciseSettingsStore implements ExerciseSettingsStore {
  MemoryExerciseSettingsStore([this._settings = const ExerciseSettings()]);

  ExerciseSettings _settings;

  @override
  ExerciseSettings load() => _settings;

  @override
  Future<void> save(ExerciseSettings settings) async {
    _settings = settings;
  }
}

/// Almacén real: guarda en el teléfono con shared_preferences.
class PreferencesExerciseSettingsStore implements ExerciseSettingsStore {
  PreferencesExerciseSettingsStore(this._prefs);

  static const String weightStepKey = 'step_weight_kg';
  static const String repsStepKey = 'step_reps';
  static const String durationStepKey = 'step_duration_seconds';
  static const String setsStepKey = 'step_sets';
  static const String defaultSetsKey = 'default_sets';
  static const String defaultRepsKey = 'default_reps';
  static const String defaultDurationKey = 'default_duration_seconds';

  final SharedPreferencesWithCache _prefs;

  /// Abre el almacén. Se llama una vez al iniciar la app.
  static Future<PreferencesExerciseSettingsStore> open() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {
          weightStepKey,
          repsStepKey,
          durationStepKey,
          setsStepKey,
          defaultSetsKey,
          defaultRepsKey,
          defaultDurationKey,
        },
      ),
    );
    return PreferencesExerciseSettingsStore(prefs);
  }

  @override
  ExerciseSettings load() {
    return ExerciseSettings.fromStored(
      weightStepKg: _prefs.getDouble(weightStepKey),
      repsStep: _prefs.getDouble(repsStepKey),
      durationStepSeconds: _prefs.getDouble(durationStepKey),
      setsStep: _prefs.getDouble(setsStepKey),
      defaultSets: _prefs.getInt(defaultSetsKey),
      defaultReps: _prefs.getInt(defaultRepsKey),
      defaultDurationSeconds: _prefs.getInt(defaultDurationKey),
    );
  }

  @override
  Future<void> save(ExerciseSettings settings) async {
    await _prefs.setDouble(weightStepKey, settings.weightStepKg);
    await _prefs.setDouble(repsStepKey, settings.repsStep);
    await _prefs.setDouble(durationStepKey, settings.durationStepSeconds);
    await _prefs.setDouble(setsStepKey, settings.setsStep);
    await _prefs.setInt(defaultSetsKey, settings.defaultSets);
    await _prefs.setInt(defaultRepsKey, settings.defaultReps);
    await _prefs.setInt(defaultDurationKey, settings.defaultDurationSeconds);
  }
}
