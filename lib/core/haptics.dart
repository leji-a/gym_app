import 'package:flutter/services.dart';

/// Vibraciones de la app, centralizadas para cambiarlas desde un solo lugar.
///
/// Vibrar es un extra: si el equipo no puede, falla en silencio en lugar de
/// romper lo que el usuario estaba haciendo.
abstract final class AppHaptics {
  /// Al empezar a arrastrar un elemento para reordenarlo.
  static Future<void> dragStart() => _run(HapticFeedback.mediumImpact);

  /// Un toque suave de confirmación (por ejemplo, al tildar una serie).
  static Future<void> selection() => _run(HapticFeedback.selectionClick);

  static Future<void> _run(Future<void> Function() vibrate) async {
    try {
      await vibrate();
    } catch (_) {
      // Sin vibración disponible: se ignora.
    }
  }
}
