import 'package:flutter_test/flutter_test.dart';
import 'package:sukoon/core/dates.dart';
import 'package:sukoon/features/tracker/day_selection.dart';

void main() {
  group('daysInMonth / firstOfMonth', () {
    test('knows the ordinary months', () {
      expect(daysInMonth(DateTime(2026, 1, 17)), 31);
      expect(daysInMonth(DateTime(2026, 4, 1)), 30);
      expect(daysInMonth(DateTime(2026, 2, 28)), 28);
    });

    test('handles leap Februarys and the December wrap', () {
      expect(daysInMonth(DateTime(2028, 2, 1)), 29);
      expect(daysInMonth(DateTime(2000, 2, 1)), 29); // century leap
      expect(daysInMonth(DateTime(1900, 2, 1)), 28); // century non-leap
      // month + 1 = 13 must roll into the next year, not throw.
      expect(daysInMonth(DateTime(2026, 12, 9)), 31);
    });

    test('firstOfMonth strips the day and the time', () {
      expect(firstOfMonth(DateTime(2026, 8, 24, 23, 59, 59)),
          DateTime(2026, 8, 1));
    });
  });

  group('dayInMonth — the selection travels with the heatmap', () {
    // The bug: the month chevrons moved _visibleMonth only. _monthLogs then
    // held August while _selected still pointed into July, so every prayer on
    // the check-off card rendered as unlogged and a tap read its current status
    // as null — overwriting a real prayed/jamaat/missed with the first state of
    // the cycle.
    final today = DateTime(2026, 8, 24);

    test('keeps the day number when stepping back a month', () {
      expect(
        dayInMonth(month: DateTime(2026, 7, 1), day: 24, today: today),
        DateTime(2026, 7, 24),
      );
    });

    test('clamps to a shorter month instead of overflowing into the next', () {
      // DateTime(2026, 2, 31) silently becomes 3 March — which would put the
      // selection outside the loaded month all over again.
      expect(
        dayInMonth(month: DateTime(2026, 2, 1), day: 31, today: today),
        DateTime(2026, 2, 28),
      );
      // A leap February — and a past one, so the future-day rule below does not
      // get to clamp it first.
      expect(
        dayInMonth(month: DateTime(2024, 2, 1), day: 31, today: today),
        DateTime(2024, 2, 29),
      );
    });

    test('never lands on a future day — those cells are not tappable', () {
      // Current month, day number past today.
      expect(
        dayInMonth(month: DateTime(2026, 8, 1), day: 31, today: today),
        today,
      );
      // A month entirely in the future (the chevron is disabled, but the rule
      // must not depend on that).
      expect(
        dayInMonth(month: DateTime(2026, 12, 1), day: 5, today: today),
        today,
      );
    });

    test('coming back to the current month lands on today', () {
      final away = dayInMonth(month: DateTime(2026, 7, 1), day: 24, today: today);
      final back = dayInMonth(month: DateTime(2026, 8, 1), day: away.day, today: today);
      expect(back, today);
    });

    test('an earlier day in the current month is kept, not snapped to today', () {
      expect(
        dayInMonth(month: DateTime(2026, 8, 1), day: 3, today: today),
        DateTime(2026, 8, 3),
      );
    });

    test('ignores a time component on today', () {
      expect(
        dayInMonth(
          month: DateTime(2026, 8, 1),
          day: 24,
          today: DateTime(2026, 8, 24, 21, 40),
        ),
        DateTime(2026, 8, 24),
      );
    });

    test('the result is always inside the month it was asked for', () {
      for (var m = 1; m <= 12; m++) {
        for (final d in [1, 15, 28, 29, 30, 31]) {
          final month = DateTime(2025, m, 1); // wholly in the past
          final out = dayInMonth(month: month, day: d, today: today);
          expect(out.year, 2025);
          expect(out.month, m, reason: 'day $d of month $m escaped its month');
          expect(out.day, lessThanOrEqualTo(daysInMonth(month)));
        }
      }
    });
  });

  group('rollToToday — the tab outlives midnight', () {
    // The bug: _selected and _visibleMonth were initialised from
    // DateTime.now() in the field declarations and never revisited. The tracker
    // lives in an IndexedStack, so after a night in the background the first
    // tap wrote into *yesterday's* row.
    test('does nothing while the day has not changed', () {
      final d = DateTime(2026, 8, 24);
      expect(
        rollToToday(
            anchor: d, selected: d, visibleMonth: DateTime(2026, 8, 1), today: d),
        isNull,
      );
    });

    test('moves a selection that was sitting on the old today', () {
      final roll = rollToToday(
        anchor: DateTime(2026, 8, 24),
        selected: DateTime(2026, 8, 24),
        visibleMonth: DateTime(2026, 8, 1),
        today: DateTime(2026, 8, 25),
      );
      expect(roll, isNotNull);
      expect(roll!.selected, DateTime(2026, 8, 25));
      expect(roll.visibleMonth, DateTime(2026, 8, 1));
    });

    test('leaves a deliberately chosen older day alone', () {
      // The user was reviewing the 12th. Midnight must not yank them to today.
      expect(
        rollToToday(
          anchor: DateTime(2026, 8, 24),
          selected: DateTime(2026, 8, 12),
          visibleMonth: DateTime(2026, 8, 1),
          today: DateTime(2026, 8, 25),
        ),
        isNull,
      );
    });

    test('carries the heatmap across a month boundary', () {
      final roll = rollToToday(
        anchor: DateTime(2026, 8, 31),
        selected: DateTime(2026, 8, 31),
        visibleMonth: DateTime(2026, 8, 1),
        today: DateTime(2026, 9, 1),
      );
      expect(roll!.selected, DateTime(2026, 9, 1));
      expect(roll.visibleMonth, DateTime(2026, 9, 1),
          reason: 'the heatmap must follow, or the card reads an unloaded month');
    });

    test('carries it across a year boundary too', () {
      final roll = rollToToday(
        anchor: DateTime(2026, 12, 31),
        selected: DateTime(2026, 12, 31),
        visibleMonth: DateTime(2026, 12, 1),
        today: DateTime(2027, 1, 1),
      );
      expect(roll!.selected, DateTime(2027, 1, 1));
      expect(roll.visibleMonth, DateTime(2027, 1, 1));
    });

    test('a multi-day gap still rolls exactly once, to the real today', () {
      // Phone off for a week. Nothing here is per-day, so it cannot double up.
      final roll = rollToToday(
        anchor: DateTime(2026, 8, 24),
        selected: DateTime(2026, 8, 24),
        visibleMonth: DateTime(2026, 8, 1),
        today: DateTime(2026, 8, 31),
      );
      expect(roll!.selected, DateTime(2026, 8, 31));
    });

    test('time components never make it look like a new day', () {
      // Two reads a second apart on the same date must not roll anything.
      expect(
        rollToToday(
          anchor: DateTime(2026, 8, 24, 0, 0, 1),
          selected: DateTime(2026, 8, 24, 0, 0, 1),
          visibleMonth: DateTime(2026, 8, 1),
          today: DateTime(2026, 8, 24, 23, 59, 59),
        ),
        isNull,
      );
    });
  });
}
