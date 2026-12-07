/// `2026-12-07` for the calendar day of [day], ignoring the clock time.
String formatIsoDate(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// A real `YYYY-MM-DD` date, or null when [key] is missing or impossible.
DateTime? parseIsoDate(String key) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(key)) return null;
  final parsed = DateTime.tryParse(key);
  if (parsed == null || formatIsoDate(parsed) != key) return null;
  return DateTime(parsed.year, parsed.month, parsed.day);
}

/// True when [day] is in `[start, end)`. [end] is exclusive.
bool dateInRange(DateTime day, DateTime start, DateTime end) {
  final date = DateTime(day.year, day.month, day.day);
  return !date.isBefore(start) && date.isBefore(end);
}
