/// Pure date-selection rules for the tracker screen.
///
/// Both rules here fix silent data corruption, which is why they live outside
/// the widget: the check-off card reads its statuses out of the *one* month the
/// screen has loaded, and writes a tap to `dateKey(selected)`. Any moment the
/// selection points somewhere that month map does not cover, every prayer
/// renders as unlogged and a tap computes its next status from `null` — quietly
/// overwriting whatever was really recorded.
///
/// PURE DART — no Flutter imports, so both rules are directly testable.
library;

import 'package:sukoon/core/dates.dart';

/// Which day the check-off card should show once the heatmap moves to [month].
///
/// Keeps the day number the user was already looking at, clamped to the length
/// of the new month (Jan 31 → Feb 28), and never returns a day after [today]:
/// future cells are not tappable in the heatmap, so the selection must not land
/// in one either. Walking away from the current month and back therefore comes
/// home to today.
DateTime dayInMonth({
  required DateTime month,
  required int day,
  required DateTime today,
}) {
  final t = dateOnly(today);
  final candidate = DateTime(
    month.year,
    month.month,
    day.clamp(1, daysInMonth(month)),
  );
  return candidate.isAfter(t) ? t : candidate;
}

/// Where the tracker should point after the calendar day rolls over underneath
/// it, or null when nothing has to move.
///
/// The tracker tab is built once and lives inside an IndexedStack, so its State
/// can outlive midnight. [anchor] is the day it last re-anchored to. A selection
/// that was sitting on that day follows the clock forward; a deliberately
/// chosen older day is left exactly where the user put it.
({DateTime selected, DateTime visibleMonth})? rollToToday({
  required DateTime anchor,
  required DateTime selected,
  required DateTime visibleMonth,
  required DateTime today,
}) {
  final t = dateOnly(today);
  if (t == dateOnly(anchor)) return null;
  if (dateOnly(selected) != dateOnly(anchor)) return null;
  return (selected: t, visibleMonth: firstOfMonth(t));
}
