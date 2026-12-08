/// La fecha sin hora (a medianoche, hora local).
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Primer día del mes de [date].
DateTime firstDayOfMonth(DateTime date) => DateTime(date.year, date.month);

/// Suma (o resta) meses a un mes, ajustando el año si hace falta.
DateTime addMonths(DateTime month, int delta) {
  return DateTime(month.year, month.month + delta);
}

/// Celdas de un calendario mensual con semanas de lunes a domingo.
///
/// Los lugares anteriores al día 1 y posteriores al último día son `null`,
/// de modo que la cantidad de celdas siempre es múltiplo de 7.
List<DateTime?> monthCells(DateTime month) {
  final first = firstDayOfMonth(month);
  final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
  final leadingBlanks = first.weekday - 1;

  final cells = <DateTime?>[
    for (var i = 0; i < leadingBlanks; i++) null,
    for (var day = 1; day <= daysInMonth; day++)
      DateTime(first.year, first.month, day),
  ];
  while (cells.length % 7 != 0) {
    cells.add(null);
  }
  return cells;
}
