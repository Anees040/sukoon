import 'package:flutter_test/flutter_test.dart';
import 'package:sukoon/constants.dart';
import 'package:sukoon/prayer/prayer_window.dart';

void main() {
  // A plausible Karachi-ish August day.
  final sunrise = DateTime(2026, 8, 24, 6, 5);
  final zuhr = DateTime(2026, 8, 24, 12, 35);
  final asr = DateTime(2026, 8, 24, 16, 10);
  final maghrib = DateTime(2026, 8, 24, 19, 5);
  final isha = DateTime(2026, 8, 24, 20, 20);
  final nextFajr = DateTime(2026, 8, 25, 4, 45);

  Map<String, DateTime> ends() => prayerWindowEnds(
        sunrise: sunrise,
        zuhr: zuhr,
        asr: asr,
        maghrib: maghrib,
        isha: isha,
        nextFajr: nextFajr,
      );

  group('prayerWindowEnds', () {
    test('each prayer ends where the next one begins, Fajr at sunrise', () {
      final w = ends();
      expect(w[PrayerKeys.fajr], sunrise);
      expect(w[PrayerKeys.zuhr], asr);
      expect(w[PrayerKeys.asr], maghrib);
      expect(w[PrayerKeys.maghrib], isha);
      expect(w[PrayerKeys.isha], nextFajr);
    });

    test('Zuhr does NOT end at its own adhan (the old bug)', () {
      // The auto-miss trigger used to be the prayer's start time, which made a
      // 4 PM log of a 12:35 PM Zuhr look like a miss.
      final w = ends();
      expect(w[PrayerKeys.zuhr]!.isAfter(zuhr), isTrue);
    });

    test('window map is monotonic', () {
      final w = ends();
      var prev = w[PrayerKeys.fajr]!;
      for (final p in PrayerKeys.five.skip(1)) {
        expect(w[p]!.isAfter(prev), isTrue, reason: '$p must end after $prev');
        prev = w[p]!;
      }
    });

    test('a next-Fajr that is not after Isha falls back to one hour', () {
      final w = prayerWindowEnds(
        sunrise: sunrise,
        zuhr: zuhr,
        asr: asr,
        maghrib: maghrib,
        isha: isha,
        // Degenerate (polar / odd method): "tomorrow's" Fajr before Isha.
        nextFajr: DateTime(2026, 8, 24, 19, 30),
      );
      expect(w[PrayerKeys.isha], isha.add(const Duration(hours: 1)));
      expect(w[PrayerKeys.isha]!.isAfter(w[PrayerKeys.maghrib]!), isTrue);
    });
  });

  group('lapsedUnlogged', () {
    test('mid-afternoon: only Fajr and Zuhr have lapsed', () {
      expect(
        lapsedUnlogged(
          windowEnds: ends(),
          statuses: const {},
          now: DateTime(2026, 8, 24, 17, 0),
        ),
        [PrayerKeys.fajr, PrayerKeys.zuhr],
      );
    });

    test('logged prayers are never candidates, whatever the status', () {
      expect(
        lapsedUnlogged(
          windowEnds: ends(),
          statuses: const {
            PrayerKeys.fajr: 'prayed',
            PrayerKeys.zuhr: 'jamaat',
          },
          now: DateTime(2026, 8, 24, 17, 0),
        ),
        isEmpty,
      );
    });

    test('an already-missed prayer is not re-reported', () {
      expect(
        lapsedUnlogged(
          windowEnds: ends(),
          statuses: const {PrayerKeys.fajr: 'missed'},
          now: DateTime(2026, 8, 24, 17, 0),
        ),
        [PrayerKeys.zuhr],
      );
    });

    test('exactly at the window end the prayer has lapsed', () {
      expect(
        lapsedUnlogged(
          windowEnds: ends(),
          statuses: const {},
          now: sunrise,
        ),
        [PrayerKeys.fajr],
      );
    });

    test('before Fajr ends nothing has lapsed', () {
      expect(
        lapsedUnlogged(
          windowEnds: ends(),
          statuses: const {},
          now: DateTime(2026, 8, 24, 5, 0),
        ),
        isEmpty,
      );
    });

    test('after the next Fajr the whole day has lapsed, in order', () {
      expect(
        lapsedUnlogged(
          windowEnds: ends(),
          statuses: const {},
          now: DateTime(2026, 8, 25, 5, 0),
        ),
        PrayerKeys.five,
      );
    });
  });

  group('dayFullyLapsed', () {
    test('false while Isha is still open, even late at night', () {
      expect(
        dayFullyLapsed(
          windowEnds: ends(),
          now: DateTime(2026, 8, 24, 23, 59),
        ),
        isFalse,
      );
    });

    test('true once the next Fajr arrives', () {
      expect(dayFullyLapsed(windowEnds: ends(), now: nextFajr), isTrue);
    });

    test("day D+1's first close is after day D's last close", () {
      // This is what lets the sweep stop at the first still-open day.
      final tomorrow = prayerWindowEnds(
        sunrise: DateTime(2026, 8, 25, 6, 6),
        zuhr: DateTime(2026, 8, 25, 12, 35),
        asr: DateTime(2026, 8, 25, 16, 9),
        maghrib: DateTime(2026, 8, 25, 19, 4),
        isha: DateTime(2026, 8, 25, 20, 19),
        nextFajr: DateTime(2026, 8, 26, 4, 46),
      );
      expect(
        tomorrow[PrayerKeys.fajr]!.isAfter(ends()[PrayerKeys.isha]!),
        isTrue,
      );
    });
  });

  group('windowOpen', () {
    test('false before the adhan', () {
      expect(
        windowOpen(
          prayer: PrayerKeys.asr,
          start: asr,
          windowEnds: ends(),
          now: DateTime(2026, 8, 24, 15, 0),
        ),
        isFalse,
      );
    });

    test('true between adhan and window end', () {
      expect(
        windowOpen(
          prayer: PrayerKeys.asr,
          start: asr,
          windowEnds: ends(),
          now: DateTime(2026, 8, 24, 17, 0),
        ),
        isTrue,
      );
    });

    test('false once the window has closed', () {
      expect(
        windowOpen(
          prayer: PrayerKeys.asr,
          start: asr,
          windowEnds: ends(),
          now: DateTime(2026, 8, 24, 19, 30),
        ),
        isFalse,
      );
    });

    test('Isha stays open past midnight', () {
      expect(
        windowOpen(
          prayer: PrayerKeys.isha,
          start: isha,
          windowEnds: ends(),
          now: DateTime(2026, 8, 25, 2, 0),
        ),
        isTrue,
      );
    });

    test('an unknown prayer key is treated as closed, never crashes', () {
      expect(
        windowOpen(
          prayer: PrayerKeys.witr,
          start: isha,
          windowEnds: ends(),
          now: DateTime(2026, 8, 24, 21, 0),
        ),
        isFalse,
      );
    });
  });
}
