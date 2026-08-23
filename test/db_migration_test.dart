import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:sukoon/constants.dart';
import 'package:sukoon/data/db.dart';
import 'package:sukoon/data/qaza_repository.dart';

import 'support/test_db.dart';

/// v1 → v2 upgrade path, run against real SQLite.
///
/// The contract: an existing tester opens the updated app and the number on
/// their qaza screen does not move. What changes underneath is *where* that
/// number comes from — a counter becomes a set of rows — which is what stops it
/// creeping upward on every launch.
void main() {
  setUpAll(initTestDatabase);

  late Database db;

  setUp(() async {
    db = await openMemoryDb();
  });

  tearDown(() async => db.close());

  Future<Set<String>> tables() async {
    final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'");
    return {for (final r in rows) r['name'] as String};
  }

  Future<Set<String>> columnsOf(String table) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return {for (final r in rows) r['name'] as String};
  }

  Future<Map<String, int>> owedByPrayer() async {
    final rows = await db.query('qaza_state');
    return {
      for (final r in rows) r['prayer'] as String: r['initial_owed'] as int
    };
  }

  Future<Set<String>> missedRows() async {
    final rows = await db.query('qaza_missed');
    return {
      for (final r in rows) '${r['date']}|${r['prayer']}'
    };
  }

  group('fresh install', () {
    test('creates the v2 shape', () async {
      await AppDb.debugCreate(db);
      final t = await tables();
      expect(t, contains('qaza_missed'));
      expect(t, isNot(contains('pending_missed')));
      expect(await columnsOf('prayer_log'), contains('auto'));
    });

    test('schemaVersion is 2', () {
      expect(AppDb.schemaVersion, 2);
    });
  });

  group('v1 → v2', () {
    /// A realistic v1 install: wizard estimate, some explicit misses that v1
    /// had already folded into the counter, and one pending mark it had not.
    Future<void> seedV1() async {
      await AppDb.debugCreateV1(db);

      await db.insert('qaza_state',
          {'prayer': PrayerKeys.fajr, 'initial_owed': 100, 'repaid': 10});
      await db.insert('qaza_state',
          {'prayer': PrayerKeys.isha, 'initial_owed': 100, 'repaid': 0});
      await db.insert('qaza_state',
          {'prayer': PrayerKeys.witr, 'initial_owed': 100, 'repaid': 0});

      // Folded into the counter by v1 (no pending row left behind).
      await db.insert('prayer_log', {
        'date': '2026-08-01',
        'prayer': PrayerKeys.fajr,
        'status': 'missed'
      });
      await db.insert('prayer_log', {
        'date': '2026-08-02',
        'prayer': PrayerKeys.isha,
        'status': 'missed'
      });
      // Not a miss at all — must be ignored.
      await db.insert('prayer_log', {
        'date': '2026-08-03',
        'prayer': PrayerKeys.zuhr,
        'status': 'prayed'
      });
      // Still pending in v1: never folded into any counter.
      await db.insert('prayer_log', {
        'date': '2026-08-04',
        'prayer': PrayerKeys.asr,
        'status': 'missed'
      });
      await db.insert('pending_missed',
          {'date': '2026-08-04', 'prayer': PrayerKeys.asr});
    }

    test('the visible total does not move for folded misses', () async {
      await seedV1();
      final before = await owedByPrayer();
      expect(before[PrayerKeys.fajr], 100);

      await AppDb.debugUpgrade(db, 1, 2);
      AppDb.debugSetDatabase(db);

      final after = await QazaRepository.state();
      final owed = {for (final s in after) s.prayer: s.owed};
      // 99 counter + 1 derived row = the same 100 the user saw yesterday.
      expect(owed[PrayerKeys.fajr], 100);
      expect(owed[PrayerKeys.isha], 100);
      expect(owed[PrayerKeys.witr], 100);
      expect((await owedByPrayer())[PrayerKeys.fajr], 99);
    });

    test('repayments survive untouched', () async {
      await seedV1();
      await AppDb.debugUpgrade(db, 1, 2);
      AppDb.debugSetDatabase(db);

      final fajr =
          (await QazaRepository.state()).firstWhere((s) => s.prayer == 'fajr');
      expect(fajr.repaid, 10);
      expect(fajr.remaining, 90);
    });

    test('every v1 miss becomes exactly one row, witr mirrored', () async {
      await seedV1();
      await AppDb.debugUpgrade(db, 1, 2);

      expect(await missedRows(), {
        '2026-08-01|${PrayerKeys.fajr}',
        '2026-08-02|${PrayerKeys.isha}',
        '2026-08-02|${PrayerKeys.witr}',
        '2026-08-04|${PrayerKeys.asr}', // carried over from pending_missed
      });
    });

    test('a pending mark is preserved rather than dropped', () async {
      // v1 held these outside the ledger until the wizard consumed them, so
      // they could be lost entirely. v2 counts them.
      await seedV1();
      await AppDb.debugUpgrade(db, 1, 2);
      AppDb.debugSetDatabase(db);

      final asr = (await QazaRepository.state())
          .firstWhere((s) => s.prayer == PrayerKeys.asr);
      expect(asr.estimate, 0);
      expect(asr.trackerMissed, 1);
      expect(asr.owed, 1);
    });

    test('prayed rows are never turned into debt', () async {
      await seedV1();
      await AppDb.debugUpgrade(db, 1, 2);
      final rows = await db.query('qaza_missed',
          where: 'prayer = ?', whereArgs: [PrayerKeys.zuhr]);
      expect(rows, isEmpty);
    });

    test('the counter never unwinds below zero', () async {
      await AppDb.debugCreateV1(db);
      // Counter says 1 but three misses were logged (possible if the user
      // edited the ledger down by hand).
      await db.insert('qaza_state',
          {'prayer': PrayerKeys.zuhr, 'initial_owed': 1, 'repaid': 0});
      for (final d in ['2026-08-01', '2026-08-02', '2026-08-03']) {
        await db.insert('prayer_log',
            {'date': d, 'prayer': PrayerKeys.zuhr, 'status': 'missed'});
      }

      await AppDb.debugUpgrade(db, 1, 2);
      expect((await owedByPrayer())[PrayerKeys.zuhr], 0);
      expect((await missedRows()).length, 3);
    });

    test('the v1 table is gone and the v2 shape is in place', () async {
      await seedV1();
      await AppDb.debugUpgrade(db, 1, 2);

      final t = await tables();
      expect(t, contains('qaza_missed'));
      expect(t, isNot(contains('pending_missed')));
      expect(await columnsOf('prayer_log'), contains('auto'));

      // Existing rows get auto=0 — they were the user's own taps.
      final rows = await db.query('prayer_log');
      expect(rows.every((r) => r['auto'] == 0), isTrue);
    });

    test('running the migration on an empty v1 install is a no-op', () async {
      await AppDb.debugCreateV1(db);
      await AppDb.debugUpgrade(db, 1, 2);
      AppDb.debugSetDatabase(db);

      expect(await missedRows(), isEmpty);
      expect(await QazaRepository.state(), isEmpty);
      expect(await QazaRepository.totals(), (0, 0));
    });

    test('the upgraded database is immediately idempotent', () async {
      await seedV1();
      await AppDb.debugUpgrade(db, 1, 2);
      AppDb.debugSetDatabase(db);

      // The very thing that was broken: reconciling the migrated days again
      // must not add a second row for the same miss.
      for (var i = 0; i < 20; i++) {
        await QazaRepository.reconcileDates([
          const DayReconcile(
            date: '2026-08-01',
            statuses: {PrayerKeys.fajr: 'missed'},
            excused: false,
            witrEnabled: true,
          ),
          const DayReconcile(
            date: '2026-08-02',
            statuses: {PrayerKeys.isha: 'missed'},
            excused: false,
            witrEnabled: true,
          ),
        ]);
      }
      final owed = {
        for (final s in await QazaRepository.state()) s.prayer: s.owed
      };
      expect(owed[PrayerKeys.fajr], 100);
      expect(owed[PrayerKeys.isha], 100);
      expect(owed[PrayerKeys.witr], 100);
    });
  });
}
