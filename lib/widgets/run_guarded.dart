import 'package:gym_app/core/validation_exception.dart';
import 'package:material_ui/material_ui.dart';

/// Ejecuta una acción y, si falla, avisa al usuario con un mensaje en
/// pantalla en lugar de dejar el error sin atender.
Future<void> runGuarded(
  BuildContext context,
  Future<void> Function() action,
) async {
  // Se obtiene antes de esperar, para no usar el contexto después del await.
  final messenger = ScaffoldMessenger.of(context);

  try {
    await action();
  } on ValidationException catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(error.message)));
  } catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text('No se pudo guardar el cambio: $error')),
    );
  }
}
