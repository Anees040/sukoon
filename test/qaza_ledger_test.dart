import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:sukoon/constants.dart';
import 'package:sukoon/data/db.dart';
import 'package:sukoon/data/prayer_log_repository.dart';
import 'package:sukoon/data/qaza_repository.dart';

import 'support/test_db.dart';

/// The bug this file exists for: opening the app used to add +1 qaza for the
/// same missed prayer every single time. The ledger is now derived from rows,
/// so "how many times did you run it" cannot be an input to the answer.
void main() {
  setUpAll(initTestDatabase);

  late Database db;

  setUp(() async {
    db = await openMemoryDb();
    await AppDb.debugCreate(db);
    AppDb.debugSetDatabase(db);
  });

  tearDown(() async => db.close());

  DayReconcile day(
    String date,
    Map<String, String?> statuses, {
    bool excused = false,
    bool witr = true,
  }) =>
      DayReconcile(
        date: date,
        statuses: statuses,
        excused: excused,
        witrEnabled: witr,
      );

  Future<int> missedOf(String prayer) async =>
      (await QazaRepository.missedCountByPrayer())[prayer] ?? 0;

  Future<QazaPrayerState?> stateOf(String prayer) async {
    for (final s in await QazaRepository.state()) {
      if (s.prayer == prayer) return s;
    }
    return null;
  }

  group('reconcile is idempotent', () {
    test('200 reconciles of one missed prayer still count 1', () async {
      final d = day('2026-08-20', {PrayerKeys.zuhr: PrayerStatus.missed});
      for (var i = 0; i < 200; i++) {
        await QazaRepository.reconcileDate(d);
      }
      expect(await missedOf(PrayerKeys.zuhr), 1);
      expect((await stateOf(PrayerKeys.zuhr))!.owed, 1);
    });

    test('only the first reconcile reports a change', () async {
      final d = day('2026-08-20', {PrayerKeys.fajr: PrayerStatus.missed});
      expect(await QazaRepository.reconcileDates([d]), isTrue);
      expect(await QazaRepository.reconcileDates([d]), isFalse);
      expect(await QazaRepository.reconcileDates([d]), isFalse);
    });

    test('the same prayer on different days counts once each', () async {
      for (final date in ['2026-08-18', '2026-08-19', '2026-08-20']) {
        for (var i = 0; i < 5; i++) {
          await QazaRepository.reconcileDate(
              day(date, {PrayerKeys.asr: PrayerStatus.missed}));
        }
      }
      expect(await missedOf(PrayerKeys.asr), 3);
    });
  });

  group('corrections flow both ways', () {
    test('missed → prayed removes the debt', () async {
      const date = '2026-08-20';
      await QazaRepository.reconcileDate(
          day(date, {PrayerKeys.maghrib: PrayerStatus.missed}));
      expect(await missedOf(PrayerKeys.maghrib), 1);

      await QazaRepository.reconcileDate(
          day(date, {PrayerKeys.maghrib: PrayerStatus.prayed}));
      expect(await missedOf(PrayerKeys.maghrib), 0);
    });

    test('a cleared status (back to not-logged) also clears the debt',
        () async {
      const date = '2026-08-20';
      await QazaRepository.reconcileDate(
          day(date, {PrayerKeys.fajr: PrayerStatus.missed}));
      await QazaRepository.reconcileDate(day(date, const {}));
      expect(await missedOf(PrayerKeys.fajr), 0);
    });

    test('marking a day excused clears it; un-excusing restores it', () async {
      const date = '2026-08-20';
      final statuses = {PrayerKeys.zuhr: PrayerStatus.missed};

      await QazaRepository.reconcileDate(day(date, statuses));
      expect(await missedOf(PrayerKeys.zuhr), 1);

      await QazaRepository.reconcileDate(day(date, statuses, excused: true));
      expect(await missedOf(PrayerKeys.zuhr), 0);

      await QazaRepository.reconcileDate(day(date, statuses));
      expect(await missedOf(PrayerKeys.zuhr), 1);
    });

    test('one prayer changing does not disturb the others that day', () async {
      const date = '2026-08-20';
      await QazaRepository.reconcileDate(day(date, {
        PrayerKeys.fajr: PrayerStatus.missed,
        PrayerKeys.zuhr: PrayerStatus.missed,
        PrayerKeys.asr: PrayerStatus.missed,
      }));
      await QazaRepository.reconcileDate(day(date, {
        PrayerKeys.fajr: PrayerStatus.missed,
        PrayerKeys.zuhr: PrayerStatus.jamaat,
        PrayerKeys.asr: PrayerStatus.missed,
      }));
      expect(await missedOf(PrayerKeys.fajr), 1);
      expect(await missedOf(PrayerKeys.zuhr), 0);
      expect(await missedOf(PrayerKeys.asr), 1);
    });
  });

  group('witr mirrors isha', () {
    test('a missed Isha owes witr too when witr is on', () async {
      await QazaRepository.reconcileDate(
          day('2026-08-20', {PrayerKeys.isha: PrayerStatus.missed}));
      expect(await missedOf(PrayerKeys.isha), 1);
      expect(await missedOf(PrayerKeys.witr), 1);
    });

    test('witr off owes no witr', () async {
      await QazaRepository.reconcileDate(day(
        '2026-08-20',
        {PrayerKeys.isha: PrayerStatus.missed},
        witr: false,
      ));
      expect(await missedOf(PrayerKeys.isha), 1);
      expect(await missedOf(PrayerKeys.witr), 0);
    });

    test('praying Isha clears witr as well', () async {
      const date = '2026-08-20';
      await QazaRepository.reconcileDate(
          day(date, {PrayerKeys.isha: PrayerStatus.missed}));
      await QazaRepository.reconcileDate(
          day(date, {PrayerKeys.isha: PrayerStatus.prayed}));
      expect(await missedOf(PrayerKeys.witr), 0);
    });
  });

  group('estimate and tracker misses are separate', () {
    test('owed is estimate + tracker misses', () async {
      await QazaRepository.initLedger({PrayerKeys.fajr: 10});
      await QazaRepository.reconcileDate(
          day('2026-08-20', {PrayerKeys.fajr: PrayerStatus.missed}));
      final s = (await stateOf(PrayerKeys.fajr))!;
      expect(s.estimate, 10);
      expect(s.trackerMissed, 1);
      expect(s.owed, 11);
    });

    test('re-running the wizard replaces the estimate but keeps repayments',
        () async {
      await QazaRepository.initLedger({PrayerKeys.fajr: 10});
      await QazaRepository.repay(PrayerKeys.fajr, 4, '2026-08-20');
      await QazaRepository.initLedger({PrayerKeys.fajr: 30});

      final s = (await stateOf(PrayerKeys.fajr))!;
      expect(s.estimate, 30);
      expect(s.repaid, 4);
      expect(s.remaining, 26);
    });

    test('re-running the wizard does not wipe tracker misses', () async {
      await QazaRepository.reconcileDate(
          day('2026-08-20', {PrayerKeys.asr: PrayerStatus.missed}));
      await QazaRepository.initLedger({PrayerKeys.asr: 5});
      expect(await missedOf(PrayerKeys.asr), 1);
      expect((await stateOf(PrayerKeys.asr))!.owed, 6);
    });

    test('a tracker miss is visible before the wizard has ever run', () async {
      await QazaRepository.reconcileDate(
          day('2026-08-20', {PrayerKeys.zuhr: PrayerStatus.missed}));
      expect(await QazaRepository.hasLedger(), isFalse);
      final s = (await stateOf(PrayerKeys.zuhr))!;
      expect(s.estimate, 0);
      expect(s.owed, 1);
    });

    test('totals sum owed and repaid', () async {
      await QazaRepository.initLedger(
          {PrayerKeys.fajr: 3, PrayerKeys.zuhr: 2});
      await QazaRepository.repay(PrayerKeys.fajr, 1, '2026-08-20');
      await QazaRepository.reconcileDate(
          day('2026-08-20', {PrayerKeys.asr: PrayerStatus.missed}));

      final (owed, repaid) = await QazaRepository.totals();
      expect(owed, 6); // 3 + 2 + 1 tracker
      expect(repaid, 1);
    });
  });

  group('repay', () {
    test('caps at remaining and never goes negative', () async {
      await QazaRepository.initLedger({PrayerKeys.fajr: 3});
      final res = await QazaRepository.repay(PrayerKeys.fajr, 10, '2026-08-20');
      expect(res.applied, 3);
      expect((await stateOf(PrayerKeys.fajr))!.remaining, 0);

      final again =
          await QazaRepository.repay(PrayerKeys.fajr, 5, '2026-08-20');
      expect(again.applied, 0);
      expect(again.logId, isNull);
    });

    test('a tracker-only prayer can be repaid (row is created on demand)',
        () async {
      await QazaRepository.reconcileDate(
          day('2026-08-20', {PrayerKeys.maghrib: PrayerStatus.missed}));
      final res =
          await QazaRepository.repay(PrayerKeys.maghrib, 1, '2026-08-21');
      expect(res.applied, 1);
      final s = (await stateOf(PrayerKeys.maghrib))!;
      expect(s.estimate, 0);
      expect(s.repaid, 1);
      expect(s.remaining, 0);
    });

    test('undo puts the repayment back', () async {
      await QazaRepository.initLedger({PrayerKeys.fajr: 3});
      final res = await QazaRepository.repay(PrayerKeys.fajr, 2, '2026-08-20');
      await QazaRepository.undoRepay(res.logId!);
      final s = (await stateOf(PrayerKeys.fajr))!;
      expect(s.repaid, 0);
      expect(s.remaining, 3);
    });

    test('remaining never reads negative after a correction', () async {
      // Repay a tracker miss, then correct that prayer to "prayed": the debt
      // disappears while the repayment stays on the record.
      const date = '2026-08-20';
      await QazaRepository.reconcileDate(
          day(date, {PrayerKeys.asr: PrayerStatus.missed}));
      await QazaRepository.repay(PrayerKeys.asr, 1, date);
      await QazaRepository.reconcileDate(
          day(date, {PrayerKeys.asr: PrayerStatus.prayed}));

      final s = (await stateOf(PrayerKeys.asr))!;
      expect(s.owed, 0);
      expect(s.repaid, 1);
      expect(s.remaining, 0);
    });
  });

  group('markMissedIfUnlogged', () {
    test('writes a row the first time and nothing after', () async {
      const date = '2026-08-20';
      expect(
        await PrayerLogRepository.markMissedIfUnlogged(
            date, [PrayerKeys.fajr, PrayerKeys.zuhr]),
        [PrayerKeys.fajr, PrayerKeys.zuhr],
      );
      expect(
        await PrayerLogRepository.markMissedIfUnlogged(
            date, [PrayerKeys.fajr, PrayerKeys.zuhr]),
        isEmpty,
      );
      final log = await PrayerLogRepository.day(date);
      expect(log[PrayerKeys.fajr], PrayerStatus.missed);
      expect(log[PrayerKeys.zuhr], PrayerStatus.missed);
    });

    test('can never overwrite a status the user set', () async {
      const date = '2026-08-20';
      await PrayerLogRepository.setStatus(
          date, PrayerKeys.fajr, PrayerStatus.jamaat);
      final written = await PrayerLogRepository.markMissedIfUnlogged(
          date, [PrayerKeys.fajr]);
      expect(written, isEmpty);
      expect((await PrayerLogRepository.day(date))[PrayerKeys.fajr],
          PrayerStatus.jamaat);
    });

    test('records provenance: auto=1 for the sweep, 0 for a tap', () async {
      const date = '2026-08-20';
      await PrayerLogRepository.markMissedIfUnlogged(date, [PrayerKeys.fajr]);
      await PrayerLogRepository.setStatus(
          date, PrayerKeys.zuhr, PrayerStatus.missed);
      final rows = await db.query('prayer_log', where: 'date = ?',
          whereArgs: [date], orderBy: 'prayer');
      final auto = {
        for (final r in rows) r['prayer'] as String: r['auto'] as int
      };
      expect(auto[PrayerKeys.fajr], 1);
      expect(auto[PrayerKeys.zuhr], 0);
    });

    test('an empty candidate list touches nothing', () async {
      expect(
        await PrayerLogRepository.markMissedIfUnlogged('2026-08-20', const []),
        isEmpty,
      );
      expect(await PrayerLogRepository.day('2026-08-20'), isEmpty);
    });

    test('a later tap clears the auto flag', () async {
      const date = '2026-08-20';
      await PrayerLogRepository.markMissedIfUnlogged(date, [PrayerKeys.fajr]);
      await PrayerLogRepository.setStatus(
          date, PrayerKeys.fajr, PrayerStatus.prayed);
      final rows = await db
          .query('prayer_log', where: 'date = ?', whereArgs: [date]);
      expect(rows.single['status'], PrayerStatus.prayed);
      expect(rows.single['auto'], 0);
    });
  });

  group('the full auto-miss → correction story', () {
    test('sweep marks it, user says they prayed it, debt is gone', () async {
      const date = '2026-08-20';

      // Six launches while the prayer sits unlogged and lapsed.
      for (var i = 0; i < 6; i++) {
        await PrayerLogRepository.markMissedIfUnlogged(date, [PrayerKeys.zuhr]);
        final statuses = await PrayerLogRepository.day(date);
        await QazaRepository.reconcileDate(
            day(date, Map<String, String?>.from(statuses)));
      }
      expect(await missedOf(PrayerKeys.zuhr), 1);

      // The user remembers and taps "prayed".
      await PrayerLogRepository.setStatus(
          date, PrayerKeys.zuhr, PrayerStatus.prayed);
      await QazaRepository.reconcileDate(day(
          date,
          Map<String, String?>.from(
              await PrayerLogRepository.day(date))));
      expect(await missedOf(PrayerKeys.zuhr), 0);

      // Six more launches must NOT bring it back — the row is the user's now.
      for (var i = 0; i < 6; i++) {
        await PrayerLogRepository.markMissedIfUnlogged(date, [PrayerKeys.zuhr]);
        await QazaRepository.reconcileDate(day(
            date,
            Map<String, String?>.from(
                await PrayerLogRepository.day(date))));
      }
      expect(await missedOf(PrayerKeys.zuhr), 0);
    });
  });

  group('tap cycle', () {
    test('open window can be cleared back to not-logged', () {
      String? s;
      s = PrayerStatus.nextInCycle(s);
      expect(s, PrayerStatus.prayed);
      s = PrayerStatus.nextInCycle(s);
      expect(s, PrayerStatus.jamaat);
      s = PrayerStatus.nextInCycle(s);
      expect(s, PrayerStatus.missed);
      s = PrayerStatus.nextInCycle(s);
      expect(s, isNull);
    });

    test('closed window never passes through not-logged', () {
      var s = PrayerStatus.missed;
      for (var i = 0; i < 12; i++) {
        s = PrayerStatus.nextInCycle(s, windowOpen: false)!;
        expect(s, isNotNull);
      }
      expect(
        PrayerStatus.nextInCycle(PrayerStatus.missed, windowOpen: false),
        PrayerStatus.prayed,
      );
      expect(
        PrayerStatus.nextInCycle(PrayerStatus.prayed, windowOpen: false),
        PrayerStatus.jamaat,
      );
      expect(
        PrayerStatus.nextInCycle(PrayerStatus.jamaat, windowOpen: false),
        PrayerStatus.missed,
      );
    });
  });
}
