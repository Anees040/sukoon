import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sukoon/constants.dart';
import 'package:sukoon/data/pending_log.dart';
import 'package:sukoon/data/prayer_log_repository.dart';

String q(List<Map<String, Object?>> entries) => jsonEncode(entries);

void main() {
  group('parsePendingLogs', () {
    test('empty and absent queues yield nothing', () {
      expect(parsePendingLogs(null), isEmpty);
      expect(parsePendingLogs(''), isEmpty);
      expect(parsePendingLogs('[]'), isEmpty);
    });

    test('malformed JSON is dropped, never thrown', () {
      expect(parsePendingLogs('[{"date":'), isEmpty);
      expect(parsePendingLogs('not json at all'), isEmpty);
    });

    test('a non-list payload is dropped', () {
      expect(parsePendingLogs('{"date":"2026-08-24"}'), isEmpty);
      expect(parsePendingLogs('42'), isEmpty);
    });

    test('reads a well-formed entry', () {
      final out = parsePendingLogs(q([
        {'date': '2026-08-24', 'prayer': 'asr', 'status': 'jamaat'},
      ]));
      expect(out.length, 1);
      expect(out.single.date, '2026-08-24');
      expect(out.single.prayer, PrayerKeys.asr);
      expect(out.single.status, PrayerStatus.jamaat);
    });

    test('rejects a bad date without losing the good entries around it', () {
      final out = parsePendingLogs(q([
        {'date': '24-08-2026', 'prayer': 'fajr', 'status': 'prayed'},
        {'date': '2026-8-4', 'prayer': 'zuhr', 'status': 'prayed'},
        {'date': 2026, 'prayer': 'asr', 'status': 'prayed'},
        {'date': '2026-08-24', 'prayer': 'isha', 'status': 'prayed'},
      ]));
      expect(out.map((e) => e.prayer), [PrayerKeys.isha]);
    });

    test('rejects unknown prayer keys, including witr', () {
      final out = parsePendingLogs(q([
        {'date': '2026-08-24', 'prayer': 'witr', 'status': 'prayed'},
        {'date': '2026-08-24', 'prayer': 'tahajjud', 'status': 'prayed'},
        {'date': '2026-08-24', 'prayer': '', 'status': 'prayed'},
      ]));
      expect(out, isEmpty);
    });

    test('accepts only prayed and jamaat — never missed', () {
      // The notification has no "Missed" button on purpose: auto-miss already
      // covers the negative case, so a missed status here is corrupt or forged.
      final out = parsePendingLogs(q([
        {'date': '2026-08-24', 'prayer': 'fajr', 'status': PrayerStatus.missed},
        {'date': '2026-08-24', 'prayer': 'zuhr', 'status': 'anything'},
        {'date': '2026-08-24', 'prayer': 'asr', 'status': PrayerStatus.prayed},
        {'date': '2026-08-24', 'prayer': 'isha', 'status': PrayerStatus.jamaat},
      ]));
      expect(
        out.map((e) => e.prayer).toSet(),
        {PrayerKeys.asr, PrayerKeys.isha},
      );
    });

    test('entries that are not objects are skipped', () {
      final out = parsePendingLogs('["asr", 3, null, '
          '{"date":"2026-08-24","prayer":"asr","status":"prayed"}]');
      expect(out.length, 1);
    });

    test('the last tap wins for the same day and prayer', () {
      // A double tap must not leave the ledger depending on iteration order.
      final out = parsePendingLogs(q([
        {'date': '2026-08-24', 'prayer': 'asr', 'status': 'prayed'},
        {'date': '2026-08-24', 'prayer': 'asr', 'status': 'jamaat'},
      ]));
      expect(out.length, 1);
      expect(out.single.status, PrayerStatus.jamaat);
    });

    test('the same prayer on different days is kept separately', () {
      final out = parsePendingLogs(q([
        {'date': '2026-08-23', 'prayer': 'asr', 'status': 'prayed'},
        {'date': '2026-08-24', 'prayer': 'asr', 'status': 'jamaat'},
      ]));
      expect(out.length, 2);
      expect(out.map((e) => e.date).toSet(), {'2026-08-23', '2026-08-24'});
    });
  });
}
