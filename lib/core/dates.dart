/// Date helpers shared by pure logic and UI. PURE DART — no Flutter imports.
library;

/// yyyy-MM-dd key used by the tracker/qaza DB — NOT localized, never change.
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Midnight-normalized copy (avoids DST edge cases when stepping days).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// The previous calendar day, normalized.
DateTime previousDay(DateTime d) => DateTime(d.year, d.month, d.day - 1);

/// The 1st of [d]'s month, normalized. Month identity in one comparable value.
DateTime firstOfMonth(DateTime d) => DateTime(d.year, d.month, 1);

/// How many days [d]'s month has — day 0 of the next month is the last day of
/// this one, which handles leap Februarys without a table.
int daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;

/// Inverse of [dateKey]. Returns null for anything that is not a well-formed
/// yyyy-MM-dd — a corrupted pref must not throw on launch.
DateTime? parseDateKey(String? key) {
  if (key == null || key.length != 10) return null;
  final year = int.tryParse(key.substring(0, 4));
  final month = int.tryParse(key.substring(5, 7));
  final day = int.tryParse(key.substring(8, 10));
  if (year == null || month == null || day == null) return null;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  return DateTime(year, month, day);
}
