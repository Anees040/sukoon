import 'package:flutter_test/flutter_test.dart';
import 'package:sukoon/prayer/prayer_service.dart';

/// Field-by-field, because [DayTimes] has no `==` — two separate computations of
/// the same day are different objects holding identical times.
void expectSameTimes(DayTimes a, DayTimes b, {String reason = ''}) {
  expect(a.day, b.day, reason: 'day $reason');
  expect(a.fajr, b.fajr, reason: 'fajr $reason');
  expect(a.sunrise, b.sunrise, reason: 'sunrise $reason');
  expect(a.zuhr, b.zuhr, reason: 'zuhr $reason');
  expect(a.asr, b.asr, reason: 'asr $reason');
  expect(a.maghrib, b.maghrib, reason: 'maghrib $reason');
  expect(a.isha, b.isha, reason: 'isha $reason');
}

void main() {
  // Karachi, and the app's defaults.
  const lat = 24.8607;
  const lng = 67.0011;
  const method = 'karachi';
  const madhab = 'hanafi';

  DayTimes day(
    DateTime d, {
    double la = lat,
    double ln = lng,
    String me = method,
    String ma = madhab,
  }) =>
      PrayerService.forDay(day: d, lat: la, lng: ln, method: me, madhab: ma);

  setUp(PrayerService.clearCache);

  group('forDay memo', () {
    test('the second ask for the same day is the same object', () {
      final a = day(DateTime(2026, 8, 24));
      final b = day(DateTime(2026, 8, 24));
      expect(b, same(a));
      expect(PrayerService.cachedDays, 1);
    });

    test('a memoised day matches a freshly computed one', () {
      final cached = day(DateTime(2026, 8, 24));
      PrayerService.clearCache();
      final fresh = day(DateTime(2026, 8, 24));
      expect(fresh, isNot(same(cached)));
      expectSameTimes(cached, fresh);
    });

    test('the time of day is not part of the answer', () {
      // The home screen asks once a second with DateTime.now(); every one of
      // those must land on the same entry.
      final atMidnight = day(DateTime(2026, 8, 24));
      final atNoon = day(DateTime(2026, 8, 24, 12, 34, 56));
      expect(atNoon, same(atMidnight));
      expect(PrayerService.cachedDays, 1);
      expect(atNoon.day, DateTime(2026, 8, 24),
          reason: 'DayTimes.day must stay normalised to local midnight');
    });

    test('every input that changes the answer also changes the key', () {
      final base = day(DateTime(2026, 8, 24));

      expect(day(DateTime(2026, 8, 25)), isNot(same(base)), reason: 'date');
      expect(day(DateTime(2026, 8, 24), la: 31.5204), isNot(same(base)),
          reason: 'latitude');
      expect(day(DateTime(2026, 8, 24), ln: 74.3587), isNot(same(base)),
          reason: 'longitude');
      expect(day(DateTime(2026, 8, 24), me: 'mwl'), isNot(same(base)),
          reason: 'method');
      expect(day(DateTime(2026, 8, 24), ma: 'shafi'), isNot(same(base)),
          reason: 'madhab');
    });

    test('a different madhab really does move Asr — the key earns its keep', () {
      final hanafi = day(DateTime(2026, 8, 24));
      final shafi = day(DateTime(2026, 8, 24), ma: 'shafi');
      expect(shafi.asr, isNot(hanafi.asr));
      expect(shafi.fajr, hanafi.fajr, reason: 'madhab only shifts Asr');
    });

    test('a different city really does move Fajr', () {
      final karachi = day(DateTime(2026, 8, 24));
      final lahore = day(DateTime(2026, 8, 24), la: 31.5204, ln: 74.3587);
      expect(lahore.fajr, isNot(karachi.fajr));
    });
  });

  group('forDay memo bounds', () {
    test('the cache stops growing, and keeps the days most recently asked for',
        () {
      // Far more days than the limit, walked in order the way every caller
      // does (the scheduler's 30, the sweep's 61, a month of chevron taps).
      final first = day(DateTime(2026, 1, 1));
      for (var i = 1; i < 200; i++) {
        day(DateTime(2026, 1, 1 + i));
      }
      final last = day(DateTime(2026, 1, 200));

      expect(PrayerService.cachedDays, lessThanOrEqualTo(96),
          reason: 'FIFO eviction must bound the map');
      expect(PrayerService.cachedDays, greaterThan(1),
          reason: 'it must still be memoising something');
      expect(day(DateTime(2026, 1, 200)), same(last),
          reason: 'the newest entry survives');

      final firstAgain = day(DateTime(2026, 1, 1));
      expect(firstAgain, isNot(same(first)),
          reason: 'the oldest entry was evicted, not kept forever');
      expectSameTimes(firstAgain, first,
          reason: '(recompute after eviction must agree)');
    });

    test('clearCache empties it', () {
      day(DateTime(2026, 8, 24));
      day(DateTime(2026, 8, 25));
      expect(PrayerService.cachedDays, 2);
      PrayerService.clearCache();
      expect(PrayerService.cachedDays, 0);
    });
  });

  group('range and next go through the memo', () {
    test('range of 30 days caches 30 days, and a second range is all hits', () {
      final a = PrayerService.range(
          from: DateTime(2026, 8, 24),
          count: 30,
          lat: lat,
          lng: lng,
          method: method,
          madhab: madhab);
      expect(PrayerService.cachedDays, 30);

      final b = PrayerService.range(
          from: DateTime(2026, 8, 24),
          count: 30,
          lat: lat,
          lng: lng,
          method: method,
          madhab: madhab);
      expect(PrayerService.cachedDays, 30, reason: 'no new entries');
      for (var i = 0; i < 30; i++) {
        expect(b[i], same(a[i]), reason: 'day $i');
      }
    });

    test('range crosses a month end without gaps or repeats', () {
      final r = PrayerService.range(
          from: DateTime(2026, 8, 30),
          count: 4,
          lat: lat,
          lng: lng,
          method: method,
          madhab: madhab);
      expect(r.map((d) => d.day).toList(), [
        DateTime(2026, 8, 30),
        DateTime(2026, 8, 31),
        DateTime(2026, 9, 1),
        DateTime(2026, 9, 2),
      ]);
    });

    test('next returns a future prayer and reuses the memo', () {
      final today = day(DateTime(2026, 8, 24));
      final before = PrayerService.cachedDays;
      final n = PrayerService.next(
          now: DateTime(2026, 8, 24, 5, 0),
          lat: lat,
          lng: lng,
          method: method,
          madhab: madhab);
      expect(n.time.isAfter(DateTime(2026, 8, 24, 5, 0)), isTrue);
      expect(PrayerService.cachedDays, before,
          reason: 'today was already memoised; next() must not recompute it');
      expect(day(DateTime(2026, 8, 24)), same(today));
    });

    test('next crosses midnight to tomorrow Fajr after Isha', () {
      final n = PrayerService.next(
          now: DateTime(2026, 8, 24, 23, 55),
          lat: lat,
          lng: lng,
          method: method,
          madhab: madhab);
      expect(n.prayer, 'fajr');
      expect(n.time.day, 25);
    });
  });
}
