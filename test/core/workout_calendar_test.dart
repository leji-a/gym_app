import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/calendar_grid.dart';

void main() {
  test('dateOnly quita la hora e isSameDay compara solo el día', () {
    final noon = DateTime(2026, 12, 6, 12, 30);

    expect(dateOnly(noon), DateTime(2026, 12, 6));
    expect(isSameDay(noon, DateTime(2026, 12, 6, 23, 59)), isTrue);
    expect(isSameDay(noon, DateTime(2026, 12, 7)), isFalse);
  });

  test('addMonths cruza el límite del año hacia ambos lados', () {
    expect(addMonths(DateTime(2026, 12), 1), DateTime(2027, 1));
    expect(addMonths(DateTime(2026, 1), -1), DateTime(2025, 12));
    expect(addMonths(DateTime(2026, 5), 0), DateTime(2026, 5));
  });

  test('monthCells de diciembre de 2026 (empieza en martes)', () {
    final cells = monthCells(DateTime(2026, 12, 15));

    expect(cells.length, 35);
    expect(cells.length % 7, 0);
    expect(cells[0], isNull);
    expect(cells[1], DateTime(2026, 12, 1));
    expect(cells[31], DateTime(2026, 12, 31));
    expect(cells.whereType<DateTime>().length, 31);
  });

  test('monthCells de un mes que empieza en lunes y tiene 28 días', () {
    // Febrero de 2027 empieza en lunes y no es bisiesto.
    final cells = monthCells(DateTime(2027, 2));

    expect(cells.length, 28);
    expect(cells.first, DateTime(2027, 2, 1));
    expect(cells.last, DateTime(2027, 2, 28));
  });
}
