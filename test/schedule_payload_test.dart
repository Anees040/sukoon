import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sukoon/constants.dart';
import 'package:sukoon/prayer/schedule_payload.dart';

Map<String, DateTime> dayTimes(DateTime base) => {
      PrayerKeys.fajr: DateTime(base.year, base.month, base.day, 5, 0),
      PrayerKeys.zuhr: DateTime(base.year, base.month, base.day, 12, 30),
      PrayerKeys.asr: DateTime(base.year, base.month, base.day, 16, 0),
      PrayerKeys.maghrib: DateTime(base.year, base.month, base.day, 18, 45),
      PrayerKeys.isha: DateTime(base.year, base.month, base.day, 20, 15),
    };

ScheduleDay day(DateTime base, String date) =>
    ScheduleDay(date: date, times: dayTimes(base));

void main() {
  final d1 = DateTime(2026, 8, 11);
  final d2 = DateTime(2026, 8, 12);
  final now = DateTime(2026, 8, 11, 10, 0); // after fajr, before zuhr

  final days = [day(d1, '2026-08-11'), day(d2, '2026-08-12')];

  List<PrayerInstant> build({
    bool Function(String)? enabled,
    InstantText? preTitle,
  }) =>
      buildInstants(
        days: days,
        isEnabled: enabled ?? (_) => true,
        silenceMinutes: 20,
        now: now,
        titleBuilder: (k, s, e) => 'title:$k',
        bodyBuilder: (k, s, e) => 'body:$k',
        preTitleBuilder: preTitle,
      );

  List<LogReminder> buildLogs({int silence = 20, int delay = 10}) =>
      buildLogReminders(
        days: days,
        silenceMinutes: silence,
        delayMinutes: delay,
        now: now,
        titleBuilder: (k, date, at) => 'log:$k',
      );

  group('buildInstants', () {
    test('drops past prayers, keeps future, sorted ascending', () {
      final list = build();
      expect(list.length, 9); // 10 slots − day-1 fajr (already past)
      expect(list.first.prayer, PrayerKeys.zuhr);
      for (var i = 1; i < list.length; i++) {
        expect(
          list[i].startMillis >= list[i - 1].startMillis,
          isTrue,
          reason: 'instants must be sorted',
        );
      }
    });

    test('skips disabled prayers', () {
      final list = build(enabled: (k) => k != PrayerKeys.asr);
      expect(list.length, 7);
      expect(list.any((i) => i.prayer == PrayerKeys.asr), isFalse);
    });

    test('end = start + silence window', () {
      for (final i in build()) {
        expect(i.endMillis - i.startMillis, 20 * 60 * 1000);
      }
    });

    test('titles/bodies are pre-localized per instant', () {
      final zuhr = build().first;
      expect(zuhr.notifTitle, 'title:${PrayerKeys.zuhr}');
      expect(zuhr.notifBody, 'body:${PrayerKeys.zuhr}');
    });
  });

  group('buildLogReminders', () {
    test('fires after the silence window closes, plus the delay', () {
      final zuhr = buildLogs().first;
      expect(zuhr.prayer, PrayerKeys.zuhr);
      expect(
        DateTime.fromMillisecondsSinceEpoch(zuhr.atMillis),
        DateTime(2026, 8, 11, 12, 30).add(const Duration(minutes: 30)),
      );
    });

    test('carries the tracker date, not the fire time', () {
      // Isha on day 1 is silenced at 20:15 and nudged at 20:45 — same day. The
      // date must come from the schedule, so a nudge that slides past midnight
      // still writes yesterday's row.
      final logs = buildLogs();
      expect(
        logs.where((l) => l.prayer == PrayerKeys.isha).map((l) => l.date),
        ['2026-08-11', '2026-08-12'],
      );
    });

    test('drops nudges already in the past, sorted ascending', () {
      final logs = buildLogs();
      // Day-1 fajr (05:00 + 30m) is long gone at 10:00.
      expect(logs.length, 9);
      expect(logs.first.prayer, PrayerKeys.zuhr);
      for (var i = 1; i < logs.length; i++) {
        expect(logs[i].atMillis >= logs[i - 1].atMillis, isTrue);
      }
    });

    test('ignores the auto-silent toggles — the tracker is its own feature', () {
      // buildInstants takes isEnabled; this deliberately does not. Someone who
      // silences their own phone still wants an accurate qaza count.
      final logs = buildLogs();
      for (final key in PrayerKeys.five) {
        expect(
          logs.any((l) => l.prayer == key),
          isTrue,
          reason: '$key must still be nudged',
        );
      }
    });

    test('longer silence pushes the nudge later', () {
      final short = buildLogs(silence: 15).first.atMillis;
      final long = buildLogs(silence: 30).first.atMillis;
      expect(long - short, 15 * 60 * 1000);
    });
  });

  group('PrayerInstant.toJson', () {
    test('omits pre-azan strings when null', () {
      final j = build().first.toJson();
      expect(j.containsKey('preTitle'), isFalse);
      expect(j.containsKey('preBody'), isFalse);
      expect(j['start'], isA<int>());
      expect(j['end'], isA<int>());
    });

    test('includes pre-azan strings when provided', () {
      final j = build(preTitle: (k, s, e) => 'pre:$k').first.toJson();
      expect(j['preTitle'], 'pre:${PrayerKeys.zuhr}');
    });
  });

  group('buildSchedulePayload', () {
    Map<String, Object?> payload({
      bool masterEnabled = true,
      bool logReminderEnabled = true,
      bool nightLogEnabled = true,
    }) =>
        buildSchedulePayload(
          instants: build(),
          silenceMinutes: 20,
          masterEnabled: masterEnabled,
          notifEnabled: true,
          preAzanMinutes: 10,
          armHorizonHours: 48,
          reminderEnabled: true,
          reminderHour: 21,
          reminderMinute: 0,
          reminderTitle: 'Qaza time',
          reminderBody: 'A little tonight?',
          logReminders: buildLogs(),
          logReminderEnabled: logReminderEnabled,
          nightLogEnabled: nightLogEnabled,
          nightLogHour: 21,
          nightLogMinute: 45,
          nightLogTitle: "Today's namaz",
          nightLogBody: 'Log what you prayed.',
          endNowLabel: 'End now',
          delay15Label: '+15m (Jamat later)',
          delay30Label: '+30m',
          logBody: 'Tap to log it.',
          logPrayedLabel: 'Prayed',
          logJamaatLabel: "Jama'at",
          logSavedLabel: 'Saved',
        );

    test('is versioned, JSON-safe, and matches the Kotlin contract', () {
      expect(payload()['version'], 2);

      // Round-trip through real JSON — the native side stores this string.
      final decoded =
          jsonDecode(jsonEncode(payload())) as Map<String, dynamic>;
      expect(decoded['masterEnabled'], isTrue);
      expect(decoded['silenceMinutes'], 20);
      expect(decoded['preAzanMinutes'], 10);
      expect(decoded['armHorizonHours'], 48);
      expect((decoded['instants'] as List).length, 9);
      expect(decoded['reminder']['hour'], 21);
      expect(decoded['reminder']['enabled'], isTrue);
      expect(decoded['strings']['endNow'], 'End now');
      expect(decoded['strings']['delay15'], '+15m (Jamat later)');
      expect(decoded['strings']['delay30'], '+30m');
    });

    test('carries the log nudges and their shared strings', () {
      final decoded =
          jsonDecode(jsonEncode(payload())) as Map<String, dynamic>;
      final logs = decoded['logs'] as List;
      expect(logs.length, 9);
      expect(logs.first['prayer'], PrayerKeys.zuhr);
      expect(logs.first['date'], '2026-08-11');
      expect(logs.first['at'], isA<int>());
      expect(logs.first['title'], 'log:${PrayerKeys.zuhr}');
      // Shared once, not repeated per nudge — 30 days of these has to stay small.
      expect(logs.first.containsKey('body'), isFalse);
      expect(decoded['logReminder']['enabled'], isTrue);
      expect(decoded['strings']['logBody'], 'Tap to log it.');
      expect(decoded['strings']['logPrayed'], 'Prayed');
      expect(decoded['strings']['logJamaat'], "Jama'at");
      expect(decoded['strings']['logSaved'], 'Saved');
    });

    test('carries the nightly log block', () {
      final decoded =
          jsonDecode(jsonEncode(payload())) as Map<String, dynamic>;
      expect(decoded['nightLog']['enabled'], isTrue);
      expect(decoded['nightLog']['hour'], 21);
      expect(decoded['nightLog']['minute'], 45);
      expect(decoded['nightLog']['title'], "Today's namaz");
    });

    test('tracker nudges survive auto-silent being off', () {
      // Kotlin gates only the silence windows on masterEnabled; the nudge flags
      // are independent, so the payload must keep saying so.
      final decoded = jsonDecode(jsonEncode(payload(masterEnabled: false)))
          as Map<String, dynamic>;
      expect(decoded['masterEnabled'], isFalse);
      expect(decoded['logReminder']['enabled'], isTrue);
      expect(decoded['nightLog']['enabled'], isTrue);
      expect((decoded['logs'] as List), isNotEmpty);
    });

    test('nudge switches are honoured independently', () {
      final decoded = jsonDecode(jsonEncode(
              payload(logReminderEnabled: false, nightLogEnabled: false)))
          as Map<String, dynamic>;
      expect(decoded['logReminder']['enabled'], isFalse);
      expect(decoded['nightLog']['enabled'], isFalse);
    });
  });
}
