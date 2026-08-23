/// Quick "Prayed" / "Jama'at" taps made on a log-reminder notification while
/// the app was closed.
///
/// PURE DART parsing — unit tested in test/pending_log_test.dart. The Kotlin
/// receiver cannot touch sqflite (no Flutter engine in a broadcast receiver), so
/// it appends taps to a JSON queue in native prefs and Dart applies them on the
/// next open — before the auto-miss sweep runs, so a prayer the user already
/// logged from the lock screen is never counted as qaza.
library;

import 'dart:convert';

import 'package:sukoon/constants.dart';
import 'package:sukoon/data/prayer_log_repository.dart';

class PendingLog {
  const PendingLog({
    required this.date,
    required this.prayer,
    required this.status,
  });

  /// yyyy-MM-dd tracker row.
  final String date;
  final String prayer;
  final String status;
}

final RegExp _dateKeyPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Parses the native queue, dropping anything malformed rather than guessing.
///
/// Only `prayed` and `jamaat` are accepted: the notification offers no "Missed"
/// button on purpose (auto-miss already covers the negative case, and a shaming
/// button has no place on a lock screen), so any other status is a corrupted or
/// forged entry.
///
/// Later entries win for the same (date, prayer) — a double tap must not leave
/// the ledger depending on iteration order.
List<PendingLog> parsePendingLogs(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } catch (_) {
    return const [];
  }
  if (decoded is! List) return const [];

  final byRow = <String, PendingLog>{};
  for (final entry in decoded) {
    if (entry is! Map) continue;
    final date = entry['date'];
    final prayer = entry['prayer'];
    final status = entry['status'];
    if (date is! String || !_dateKeyPattern.hasMatch(date)) continue;
    if (prayer is! String || !PrayerKeys.five.contains(prayer)) continue;
    if (status != PrayerStatus.prayed && status != PrayerStatus.jamaat) {
      continue;
    }
    byRow['$date|$prayer'] = PendingLog(
      date: date,
      prayer: prayer,
      status: status as String,
    );
  }
  return byRow.values.toList(growable: false);
}
