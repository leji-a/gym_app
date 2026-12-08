const List<String> _monthNames = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

const List<String> _monthShort = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

const List<String> _weekdayNames = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

const List<String> _weekdayShort = [
  'lun',
  'mar',
  'mié',
  'jue',
  'vie',
  'sáb',
  'dom',
];

/// Iniciales de los días, empezando en lunes.
const List<String> weekdayInitials = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

/// "Diciembre 2026".
String formatMonthYear(DateTime date) {
  final month = _monthNames[date.month - 1];
  return '${month[0].toUpperCase()}${month.substring(1)} ${date.year}';
}

/// "6 dic 2026".
String formatShortDate(DateTime date) {
  return '${date.day} ${_monthShort[date.month - 1]} ${date.year}';
}

/// "dom 6 dic 2026".
String formatWeekdayShortDate(DateTime date) {
  return '${_weekdayShort[date.weekday - 1]} ${formatShortDate(date)}';
}

/// "domingo 6 de diciembre de 2026".
String formatFullDate(DateTime date) {
  return '${_weekdayNames[date.weekday - 1]} ${date.day} de '
      '${_monthNames[date.month - 1]} de ${date.year}';
}

/// Hora en formato de 24 horas: "09:05".
String formatTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
