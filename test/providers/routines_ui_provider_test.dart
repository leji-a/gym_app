import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/providers/routines_ui_provider.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
  });

  tearDown(() {
    container.dispose();
  });

  RoutinesUiNotifier notifier() => container.read(routinesUiProvider.notifier);
  RoutinesUiState ui() => container.read(routinesUiProvider);

  test('arranca sin ninguna rutina desplegada', () {
    expect(ui().expandedId, isNull);
    expect(ui().editing, isFalse);
  });

  test('desplegar una rutina contrae la anterior', () {
    notifier().toggle(1);
    expect(ui().isExpanded(1), isTrue);

    notifier().toggle(2);
    expect(ui().isExpanded(1), isFalse);
    expect(ui().isExpanded(2), isTrue);
  });

  test('tocar la rutina desplegada la contrae', () {
    notifier().toggle(1);
    notifier().toggle(1);

    expect(ui().expandedId, isNull);
  });

  test('se puede entrar y salir del modo edición', () {
    notifier().toggle(1);
    notifier().startEditing(1);
    expect(ui().isEditing(1), isTrue);

    notifier().stopEditing();
    expect(ui().isEditing(1), isFalse);
    expect(ui().isExpanded(1), isTrue);
  });

  test('cambiar de rutina sale del modo edición', () {
    notifier().startEditing(1);
    notifier().toggle(2);

    expect(ui().isEditing(1), isFalse);
    expect(ui().isEditing(2), isFalse);
    expect(ui().isExpanded(2), isTrue);
  });

  test('expand puede abrir directamente en modo edición', () {
    notifier().expand(3, editing: true);

    expect(ui().isExpanded(3), isTrue);
    expect(ui().isEditing(3), isTrue);
  });
}
