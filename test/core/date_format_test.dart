import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/date_format.dart';

void main() {
  // El 6 de diciembre de 2026 es domingo.
  final date = DateTime(2026, 12, 6, 9, 5);

  test('formatMonthYear usa el mes en español con mayúscula inicial', () {
    expect(formatMonthYear(date), 'Diciembre 2026');
  });

  test('formatShortDate abrevia el mes', () {
    expect(formatShortDate(date), '6 dic 2026');
  });

  test('formatWeekdayShortDate agrega el día de la semana abreviado', () {
    expect(formatWeekdayShortDate(date), 'dom 6 dic 2026');
  });

  test('formatFullDate escribe la fecha completa', () {
    expect(formatFullDate(date), 'domingo 6 de diciembre de 2026');
  });

  test('formatTime usa 24 horas con ceros a la izquierda', () {
    expect(formatTime(date), '09:05');
    expect(formatTime(DateTime(2026, 1, 1, 18, 40)), '18:40');
  });
}
