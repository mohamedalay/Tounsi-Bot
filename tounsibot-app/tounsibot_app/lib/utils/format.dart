/// Formatage des dates en français, sans dépendance externe (pas de package intl).

String _two(int n) => n.toString().padLeft(2, '0');

String formatHour(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// « Aujourd'hui », « Hier » ou « 02/12/2026 » (séparateur de jour dans une discussion).
String formatDay(DateTime t) {
  final now = DateTime.now();
  if (_sameDay(t, now)) return 'Aujourd\u2019hui';
  if (_sameDay(t, now.subtract(const Duration(days: 1)))) return 'Hier';
  return '${_two(t.day)}/${_two(t.month)}/${t.year}';
}

/// « 14:05 » (aujourd'hui), « Hier 14:05 » ou « 02/12 14:05 » (cartes de conversation).
String formatShort(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  if (_sameDay(t, now)) return formatHour(t);
  if (_sameDay(t, now.subtract(const Duration(days: 1)))) return 'Hier ${formatHour(t)}';
  if (t.year == now.year) return '${_two(t.day)}/${_two(t.month)} ${formatHour(t)}';
  return '${_two(t.day)}/${_two(t.month)}/${t.year}';
}

/// « 2026-12-02 » : format attendu par les paramètres du/au de l'API.
String formatApiDate(DateTime t) => '${t.year}-${_two(t.month)}-${_two(t.day)}';

bool sameDay(DateTime a, DateTime b) => _sameDay(a, b);
