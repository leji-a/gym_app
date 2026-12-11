import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/models/exercise_settings.dart';
import 'package:gym_app/repositories/exercise_settings_store.dart';

/// Almacén de los ajustes. Por defecto es en memoria; `main` lo reemplaza
/// por el real, y las pruebas por uno falso.
final exerciseSettingsStoreProvider = Provider<ExerciseSettingsStore>(
  (ref) => MemoryExerciseSettingsStore(),
);

class ExerciseSettingsNotifier extends Notifier<ExerciseSettings> {
  @override
  ExerciseSettings build() => ref.read(exerciseSettingsStoreProvider).load();

  Future<void> update(ExerciseSettings next) async {
    if (next == state) return;

    // El cambio se ve al instante; guardarlo ocurre después.
    state = next;
    try {
      await ref.read(exerciseSettingsStoreProvider).save(next);
    } catch (_) {
      // Si no se pudo guardar, el cambio sigue valiendo en esta sesión.
    }
  }

  /// Vuelve a los valores de fábrica.
  Future<void> reset() => update(const ExerciseSettings());
}

final exerciseSettingsProvider =
    NotifierProvider<ExerciseSettingsNotifier, ExerciseSettings>(
      ExerciseSettingsNotifier.new,
    );
