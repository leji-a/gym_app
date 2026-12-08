import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/exercise_name.dart';

void main() {
  group('normalizeExerciseName', () {
    test('ignora mayúsculas y minúsculas', () {
      expect(normalizeExerciseName('Press Banca'), 'press banca');
      expect(normalizeExerciseName('PRESS BANCA'), 'press banca');
    });

    test('elimina espacios al inicio y al final', () {
      expect(normalizeExerciseName('  Sentadillas  '), 'sentadillas');
    });

    test('colapsa espacios repetidos y tabulaciones', () {
      expect(
        normalizeExerciseName('Press   banca\tinclinado'),
        'press banca inclinado',
      );
    });

    test('nombres equivalentes producen la misma clave', () {
      expect(
        normalizeExerciseName(' Peso  muerto barra '),
        normalizeExerciseName('peso muerto BARRA'),
      );
    });

    test('conserva los acentos y no mezcla ejercicios distintos', () {
      expect(normalizeExerciseName('Búlgaras'), 'búlgaras');
      expect(
        normalizeExerciseName('Búlgaras'),
        isNot(normalizeExerciseName('Bulgaras')),
      );
    });
  });
}
