/// Prayer *window* math — when a prayer stops being on-time and becomes qaza.
///
/// Pure Dart: no Flutter, no plugins, no DB. Unit-tested in
/// test/prayer_window_test.dart.
///
/// A prayer's window runs from its own adhan until the NEXT prayer begins.
/// The two exceptions that matter:
///   * Fajr ends at sunrise (not at Zuhr) — the classical rule.
///   * Isha ends at the next day's Fajr, so it spans midnight.
///
/// Nothing here decides whether a prayer *was* prayed; it only says whether
/// the chance to pray it on time has passed. The tracker never auto-marks a
/// miss before the window closes, which is why "Zuhr at 1:05 PM, marked at
/// 4:00 PM" is still a normal on-time log and not a qaza.
library;

import 'package:sukoon/constants.dart';

/// The instant each of the five prayers stops being on-time.
///
/// [nextFajr] is the following calendar day's Fajr — the caller must compute
/// it, because Isha's window crosses midnight.
Map<String, DateTime> prayerWindowEnds({
  required DateTime sunrise,
  required DateTime zuhr,
  required DateTime asr,
  required DateTime maghrib,
  required DateTime isha,
  required DateTime nextFajr,
}) {
  // Defensive: at extreme latitudes (or with an odd calculation method) the
  // adhan library can return a next-Fajr that is not actually after Isha. A
  // non-monotonic window map would make Isha permanently "already lapsed",
  // so fall back to a one-hour window rather than emitting garbage.
  final ishaEnd =
      nextFajr.isAfter(isha) ? nextFajr : isha.add(const Duration(hours: 1));
  return {
    PrayerKeys.fajr: sunrise,
    PrayerKeys.zuhr: asr,
    PrayerKeys.asr: maghrib,
    PrayerKeys.maghrib: isha,
    PrayerKeys.isha: ishaEnd,
  };
}

/// Prayers on this day whose window has closed at [now] and that still carry
/// no status. These — and only these — are the auto-miss candidates.
///
/// Returned in [PrayerKeys.five] order so the caller's writes are stable.
List<String> lapsedUnlogged({
  required Map<String, DateTime> windowEnds,
  required Map<String, String?> statuses,
  required DateTime now,
}) {
  final out = <String>[];
  for (final prayer in PrayerKeys.five) {
    final end = windowEnds[prayer];
    if (end == null) continue;
    if (end.isAfter(now)) continue; // still time to pray it
    if (statuses[prayer] != null) continue; // user already logged something
    out.add(prayer);
  }
  return out;
}

/// True once every window for the day has closed. Only then may the sweep
/// advance its cursor past this date and never look at it again.
bool dayFullyLapsed({
  required Map<String, DateTime> windowEnds,
  required DateTime now,
}) {
  for (final prayer in PrayerKeys.five) {
    final end = windowEnds[prayer];
    if (end == null) continue;
    if (end.isAfter(now)) return false;
  }
  return true;
}

/// True while [prayer]'s window is open at [now] — i.e. its adhan has passed
/// but it is not yet qaza. The tracker uses this to decide whether tapping a
/// row may cycle back to "not logged" (open) or must stay inside
/// missed → prayed → jamat (closed).
bool windowOpen({
  required String prayer,
  required DateTime start,
  required Map<String, DateTime> windowEnds,
  required DateTime now,
}) {
  if (start.isAfter(now)) return false; // adhan hasn't happened yet
  final end = windowEnds[prayer];
  if (end == null) return false;
  return end.isAfter(now);
}
