import 'dart:collection';

import 'package:adhan/adhan.dart';

import 'package:sukoon/constants.dart';
import 'package:sukoon/prayer/prayer_window.dart';

/// One day's five prayer times (local time), plus sunrise — which is not a
/// prayer but *is* the end of Fajr's window, so the tracker needs it.
class DayTimes {
  const DayTimes({
    required this.day,
    required this.fajr,
    required this.sunrise,
    required this.zuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final DateTime day;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime zuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  /// Only the five prayers — callers iterate `toMap().keys` as "the prayers we
  /// schedule/track", so sunrise must NOT leak in here.
  Map<String, DateTime> toMap() => {
        PrayerKeys.fajr: fajr,
        PrayerKeys.zuhr: zuhr,
        PrayerKeys.asr: asr,
        PrayerKeys.maghrib: maghrib,
        PrayerKeys.isha: isha,
      };
}

class NextPrayer {
  const NextPrayer(this.prayer, this.time);
  final String prayer;
  final DateTime time;
}

/// Offline prayer time engine — thin wrapper over the adhan package.
/// Defaults: CalculationMethod.karachi + Madhab.hanafi (Pakistani Asr).
class PrayerService {
  PrayerService._();

  static CalculationParameters params({
    required String method,
    required String madhab,
  }) {
    final CalculationMethod m = switch (method) {
      'mwl' => CalculationMethod.muslim_world_league,
      'isna' => CalculationMethod.north_america,
      'egyptian' => CalculationMethod.egyptian,
      _ => CalculationMethod.karachi,
    };
    final p = m.getParameters();
    p.madhab = madhab == 'shafi' ? Madhab.shafi : Madhab.hanafi;
    return p;
  }

  static DayTimes forDay({
    required DateTime day,
    required double lat,
    required double lng,
    required String method,
    required String madhab,
  }) {
    // Local midnight — the only part of [day] the solar math reads, and the
    // value DayTimes.day carries.
    final midnight = DateTime(day.year, day.month, day.day);
    // The UTC offset is part of the key on purpose: adhan hands back wall-clock
    // DateTimes, so the same date under a different timezone (or across a DST
    // change) is a genuinely different answer — a cached one would be silently
    // an hour out.
    final key = '${midnight.year}-${midnight.month}-${midnight.day}'
        '@${midnight.timeZoneOffset.inMinutes}'
        '|$lat|$lng|$method|$madhab';
    final hit = _cache[key];
    if (hit != null) return hit;

    final t = PrayerTimes(
      Coordinates(lat, lng),
      DateComponents.from(midnight),
      params(method: method, madhab: madhab),
    );
    final out = DayTimes(
      day: midnight,
      fajr: t.fajr,
      sunrise: t.sunrise,
      zuhr: t.dhuhr,
      asr: t.asr,
      maghrib: t.maghrib,
      isha: t.isha,
    );

    if (_cache.length >= _cacheLimit) _cache.remove(_cache.keys.first);
    _cache[key] = out;
    return out;
  }

  /// Memoised [forDay] results.
  ///
  /// Prayer times are a pure function of (date, place, method, madhab), so
  /// recomputing them is pure waste — and every caller asks for the same days
  /// repeatedly: the home screen rebuilds once a second, the tracker loads a
  /// whole month per chevron tap, the scheduler walks 30 days on every resume
  /// and the auto-miss sweep can walk 61. A miss is a full solar computation;
  /// a hit is a map lookup.
  ///
  /// Insertion-ordered with FIFO eviction. Callers walk days in sequence, so
  /// the oldest entry really is the least useful, and FIFO skips the re-insert
  /// an LRU would need on every hit.
  static final LinkedHashMap<String, DayTimes> _cache =
      LinkedHashMap<String, DayTimes>();

  /// Two months of days at one location, at roughly 150 bytes an entry.
  static const int _cacheLimit = 96;

  /// Empties the memo. Only tests need this — the key already covers everything
  /// the result depends on, including the day's UTC offset, so a settings or
  /// timezone change invalidates itself.
  static void clearCache() => _cache.clear();

  /// Number of memoised days — for tests and diagnostics.
  static int get cachedDays => _cache.length;

  /// Window-end map for [today], given [tomorrow] (Isha runs to next Fajr).
  /// Kept here so callers never have to remember the Fajr→sunrise rule.
  static Map<String, DateTime> windowEndsFor(
    DayTimes today,
    DayTimes tomorrow,
  ) =>
      prayerWindowEnds(
        sunrise: today.sunrise,
        zuhr: today.zuhr,
        asr: today.asr,
        maghrib: today.maghrib,
        isha: today.isha,
        nextFajr: tomorrow.fajr,
      );

  /// The next upcoming prayer relative to [now] (crosses midnight to
  /// tomorrow's Fajr when needed).
  static NextPrayer next({
    required DateTime now,
    required double lat,
    required double lng,
    required String method,
    required String madhab,
  }) {
    for (var addDays = 0; addDays <= 1; addDays++) {
      final day = now.add(Duration(days: addDays));
      final map = forDay(
        day: day,
        lat: lat,
        lng: lng,
        method: method,
        madhab: madhab,
      ).toMap();
      for (final key in PrayerKeys.five) {
        final t = map[key]!;
        if (t.isAfter(now)) return NextPrayer(key, t);
      }
    }
    // Unreachable in practice — tomorrow always has a future Fajr.
    return NextPrayer(
      PrayerKeys.fajr,
      forDay(
        day: now.add(const Duration(days: 1)),
        lat: lat,
        lng: lng,
        method: method,
        madhab: madhab,
      ).fajr,
    );
  }

  /// [count] consecutive days of times starting at [from]'s date.
  static List<DayTimes> range({
    required DateTime from,
    int count = 7,
    required double lat,
    required double lng,
    required String method,
    required String madhab,
  }) {
    return [
      for (var i = 0; i < count; i++)
        forDay(
          day: DateTime(from.year, from.month, from.day + i),
          lat: lat,
          lng: lng,
          method: method,
          madhab: madhab,
        ),
    ];
  }
}
