import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/search_key.dart';

void main() {
  test('ignora mayúsculas, tildes y espacios de más', () {
    expect(searchKey('  Press   Militar '), 'press militar');
    expect(searchKey('DOMINADAS'), 'dominadas');
    expect(searchKey('Extensión de cuádriceps'), 'extension de cuadriceps');
  });

  test('nombres equivalentes dan la misma clave', () {
    expect(searchKey('Sentadilla'), searchKey(' sentadilla '));
  });

  test('un nombre vacío da una clave vacía', () {
    expect(searchKey('   '), '');
  });
}
