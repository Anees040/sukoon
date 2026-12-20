import 'package:flutter_test/flutter_test.dart';
import 'package:sukoon/constants.dart';
import 'package:sukoon/prayer/jamat_offset.dart';

Map<String, DateTime> day(DateTime base) => {
      PrayerKeys.fajr: DateTime(base.year, base.month, base.day, 5, 0),
      PrayerKeys.zuhr: DateTime(base.year, base.month, base.day, 13, 0),
      PrayerKeys.asr: DateTime(base.year, base.month, base.day, 16, 30),
      PrayerKeys.maghrib: DateTime(base.year, base.month, base.day, 18, 45),
      PrayerKeys.isha: DateTime(base.year, base.month, base.day, 20, 15),
    };

void main() {
  final d1 = DateTime(2026, 8, 11);
  final d2 = DateTime(2026, 8, 12);
  final days = [day(d1), day(d2)];
  const offsets = {
    PrayerKeys.fajr: 50,
    PrayerKeys.zuhr: 30,
    PrayerKeys.asr: 15,
    PrayerKeys.maghrib: 5,
    PrayerKeys.isha: 30,
  };
  int offsetFor(String k, DateTime _) => offsets[k] ?? 0;

  test('picks the earliest future jamat time, not the next adhan', () {
    // 13:10: Zuhr adhan (13:00) has passed, but Zuhr jamat (13:30) is ahead.
    final target = nextSilenceTarget(
      now: DateTime(2026, 8, 11, 13, 10),
      days: days,
      isEnabled: (_) => true,
      offsetFor: offsetFor,
    );
    expect(target, isNotNull);
    expect(target!.prayer, PrayerKeys.zuhr);
    expect(target.at, DateTime(2026, 8, 11, 13, 30));
  });

  test('skips disabled prayers', () {
    final target = nextSilenceTarget(
      now: DateTime(2026, 8, 11, 13, 10),
      days: days,
      isEnabled: (k) => k != PrayerKeys.zuhr,
      offsetFor: offsetFor,
    );
    expect(target!.prayer, PrayerKeys.asr);
    expect(target.at, DateTime(2026, 8, 11, 16, 45));
  });

  test('rolls across midnight to tomorrow Fajr jamat', () {
    final target = nextSilenceTarget(
      now: DateTime(2026, 8, 11, 22, 0),
      days: days,
      isEnabled: (_) => true,
      offsetFor: offsetFor,
    );
    expect(target!.prayer, PrayerKeys.fajr);
    expect(target.at, DateTime(2026, 8, 12, 5, 50));
  });

  test('returns null when nothing is enabled', () {
    expect(
      nextSilenceTarget(
        now: DateTime(2026, 8, 11, 13, 10),
        days: days,
        isEnabled: (_) => false,
        offsetFor: offsetFor,
      ),
      isNull,
    );
  });
}
