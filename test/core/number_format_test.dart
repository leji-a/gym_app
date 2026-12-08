import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/number_format.dart';

void main() {
  group('formatNumber', () {
    test('muestra los enteros sin decimales', () {
      expect(formatNumber(55), '55');
      expect(formatNumber(0), '0');
    });

    test('conserva los decimales reales', () {
      expect(formatNumber(17.5), '17.5');
      expect(formatNumber(2.25), '2.25');
    });

    test('un valor con decimal cero se muestra como entero', () {
      expect(formatNumber(55.0), '55');
    });
  });

  group('parseNumber', () {
    test('acepta punto y coma como separador decimal', () {
      expect(parseNumber('17.5'), 17.5);
      expect(parseNumber('17,5'), 17.5);
    });

    test('ignora espacios alrededor', () {
      expect(parseNumber(' 55 '), 55);
    });

    test('devuelve null si el texto está vacío', () {
      expect(parseNumber(''), isNull);
      expect(parseNumber('   '), isNull);
    });

    test('devuelve null si el texto no es un número', () {
      expect(parseNumber('abc'), isNull);
    });
  });
}
