import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'package:sukoon/constants.dart';
import 'package:sukoon/data/db.dart';

/// One prayer's qaza position.
///
/// [estimate] is the wizard/manual number — the user owns it and can edit it.
/// [trackerMissed] is DERIVED: it is literally `COUNT(*)` of the qaza_missed
/// rows for this prayer. Nothing increments it, so re-running reconciliation
/// (on every app launch, a hundred times a day) cannot change it. That is the
/// whole point: a missed prayer is one row, and one row counts once.
class QazaPrayerState {
  const QazaPrayerState({
    required this.prayer,
    required this.estimate,
    required this.trackerMissed,
    required this.repaid,
  });

  final String prayer;
  final int estimate;
  final int trackerMissed;
  final int repaid;

  /// Everything owed for this prayer.
  int get owed => estimate + trackerMissed;

  int get remaining {
    final r = owed - repaid;
    return r < 0 ? 0 : r;
  }
}

class RepayResult {
  const RepayResult(this.applied, this.logId);
  final int applied; // may be less than requested (capped at remaining)
  final int? logId; // null when nothing was applied
}

/// One day's tracker state, as the ledger needs to see it.
class DayReconcile {
  const DayReconcile({
    required this.date,
    required this.statuses,
    required this.excused,
    required this.witrEnabled,
  });

  /// yyyy-MM-dd.
  final String date;

  /// prayer key → status (`prayed` | `jamaat` | `missed`), or absent/null when
  /// the user has not logged anything for it.
  final Map<String, String?> statuses;

  /// Period mode — the day is excused, so it owes nothing at all.
  final bool excused;

  /// Hanafi witr follows Isha. When off, no witr is ever owed.
  final bool witrEnabled;

  /// The exact set of prayers this day should contribute to the ledger.
  Set<String> get owedPrayers {
    if (excused) return const {};
    final out = <String>{};
    for (final p in PrayerKeys.five) {
      if (statuses[p] == PrayerStatuses.missed) out.add(p);
    }
    // The tracker has no witr row — witr mirrors Isha exactly, so it can never
    // drift out of step with it.
    if (witrEnabled && out.contains(PrayerKeys.isha)) out.add(PrayerKeys.witr);
    return out;
  }
}

/// Status strings as stored in prayer_log. Duplicated from PrayerStatus so the
/// repository layer has no dependency on it (and so tests of the ledger don't
/// drag the tracker in).
class PrayerStatuses {
  static const prayed = 'prayed';
  static const jamaat = 'jamaat';
  static const missed = 'missed';
}

class QazaRepository {
  QazaRepository._();

  /// Bumped on every data mutation so listeners (e.g. QazaDashboard) can
  /// reactively reload without waiting for a tab switch or app restart.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static void _bump() => revision.value++;

  static Future<bool> hasLedger() async {
    final db = await AppDb.get();
    final rows = await db.query('qaza_state', limit: 1);
    return rows.isNotEmpty;
  }

  /// prayer → number of qaza_missed rows.
  static Future<Map<String, int>> _missedCounts(DatabaseExecutor db) async {
    final rows = await db
        .rawQuery('SELECT prayer, COUNT(*) AS c FROM qaza_missed GROUP BY prayer');
    return {
      for (final r in rows) r['prayer'] as String: (r['c'] as num).toInt()
    };
  }

  static Future<List<QazaPrayerState>> state() async {
    final db = await AppDb.get();
    final rows = await db.query('qaza_state');
    final missed = await _missedCounts(db);

    final estimate = <String, int>{};
    final repaid = <String, int>{};
    for (final r in rows) {
      final prayer = r['prayer'] as String;
      estimate[prayer] = r['initial_owed'] as int;
      repaid[prayer] = r['repaid'] as int;
    }

    // A prayer shows up if the ledger has a row for it OR the tracker has seen
    // it missed — so tracker misses are never invisible, even before the
    // wizard has been run.
    final extras = <String>{...estimate.keys, ...missed.keys}
        .where((k) => !PrayerKeys.six.contains(k))
        .toList()
      ..sort();
    final keys = <String>[
      for (final p in PrayerKeys.six)
        if (estimate.containsKey(p) || (missed[p] ?? 0) > 0) p,
      ...extras,
    ];

    return [
      for (final p in keys)
        QazaPrayerState(
          prayer: p,
          estimate: estimate[p] ?? 0,
          trackerMissed: missed[p] ?? 0,
          repaid: repaid[p] ?? 0,
        ),
    ];
  }

  /// Creates/overwrites the wizard estimate.
  /// PRESERVES repaid counts on re-runs; never resets progress. Tracker misses
  /// live in their own table and are untouched by this.
  /// (Manual query-then-write — SQLite UPSERT needs 3.24+, minSdk 24 has 3.9.)
  static Future<void> initLedger(Map<String, int> estimatePerPrayer) async {
    final db = await AppDb.get();
    await db.transaction((txn) async {
      final existing = await txn.query('qaza_state');
      final repaidBy = {
        for (final r in existing) r['prayer'] as String: r['repaid'] as int
      };
      await txn.delete('qaza_state');
      for (final e in estimatePerPrayer.entries) {
        await txn.insert('qaza_state', {
          'prayer': e.key,
          'initial_owed': e.value < 0 ? 0 : e.value,
          'repaid': repaidBy[e.key] ?? 0,
        });
      }
    });
    _bump();
  }

  /// Applies up to [count] repayments for [prayer] on [date].
  static Future<RepayResult> repay(
    String prayer,
    int count,
    String date,
  ) async {
    final db = await AppDb.get();
    final res = await db.transaction<RepayResult>((txn) async {
      final rows = await txn
          .query('qaza_state', where: 'prayer = ?', whereArgs: [prayer]);
      final missed = await txn.rawQuery(
          'SELECT COUNT(*) AS c FROM qaza_missed WHERE prayer = ?', [prayer]);
      final trackerMissed = ((missed.first['c'] as num?) ?? 0).toInt();

      final estimate = rows.isEmpty ? 0 : rows.first['initial_owed'] as int;
      final repaid = rows.isEmpty ? 0 : rows.first['repaid'] as int;
      final remaining = estimate + trackerMissed - repaid;
      final applied = count > remaining ? remaining : count;
      if (applied <= 0) return const RepayResult(0, null);

      if (rows.isEmpty) {
        // Tracker-only prayer: the ledger row is created on first repayment so
        // repaid has somewhere to live.
        await txn.insert('qaza_state',
            {'prayer': prayer, 'initial_owed': 0, 'repaid': applied});
      } else {
        await txn.update('qaza_state', {'repaid': repaid + applied},
            where: 'prayer = ?', whereArgs: [prayer]);
      }
      final logId = await txn.insert(
          'qaza_log', {'date': date, 'prayer': prayer, 'count': applied});
      return RepayResult(applied, logId);
    });
    if (res.applied > 0) _bump();
    return res;
  }

  /// Undo a repay action by its qaza_log id.
  static Future<void> undoRepay(int logId) async {
    final db = await AppDb.get();
    await db.transaction((txn) async {
      final rows =
          await txn.query('qaza_log', where: 'id = ?', whereArgs: [logId]);
      if (rows.isEmpty) return;
      final prayer = rows.first['prayer'] as String;
      final count = rows.first['count'] as int;
      await txn.delete('qaza_log', where: 'id = ?', whereArgs: [logId]);
      final st = await txn
          .query('qaza_state', where: 'prayer = ?', whereArgs: [prayer]);
      if (st.isEmpty) return;
      var repaid = (st.first['repaid'] as int) - count;
      if (repaid < 0) repaid = 0;
      await txn.update('qaza_state', {'repaid': repaid},
          where: 'prayer = ?', whereArgs: [prayer]);
    });
    _bump();
  }

  /// prayer → total repaid on [date].
  static Future<Map<String, int>> repaidOn(String date) async {
    final db = await AppDb.get();
    final rows = await db.rawQuery(
        'SELECT prayer, SUM(count) AS c FROM qaza_log WHERE date = ? '
        'GROUP BY prayer',
        [date]);
    return {
      for (final r in rows) r['prayer'] as String: (r['c'] as num).toInt()
    };
  }

  /// dateKey → total repaid that day, from [fromDate] (yyyy-MM-dd, inclusive).
  /// For plan streaks.
  static Future<Map<String, int>> dailyTotalsSince(String fromDate) async {
    final db = await AppDb.get();
    final rows = await db.rawQuery(
        'SELECT date, SUM(count) AS c FROM qaza_log WHERE date >= ? '
        'GROUP BY date',
        [fromDate]);
    return {
      for (final r in rows) r['date'] as String: (r['c'] as num).toInt()
    };
  }

  // ---- tracker integration ----

  /// Makes the ledger agree with the tracker for [day]. Idempotent by
  /// construction: it computes the set of prayers the day owes, then inserts
  /// what is missing and deletes what no longer belongs. Calling it once or a
  /// thousand times leaves the database in the same state.
  ///
  /// This is the ONLY way the tracker touches the qaza ledger.
  static Future<void> reconcileDate(DayReconcile day) =>
      reconcileDates([day]);

  /// Batch form — one transaction, one revision bump, for the catch-up sweep.
  static Future<bool> reconcileDates(List<DayReconcile> days) async {
    if (days.isEmpty) return false;
    final db = await AppDb.get();
    final changed = await db.transaction<bool>((txn) async {
      var touched = false;
      for (final day in days) {
        final want = day.owedPrayers;
        final rows = await txn.query('qaza_missed',
            columns: ['prayer'], where: 'date = ?', whereArgs: [day.date]);
        final have = {for (final r in rows) r['prayer'] as String};

        for (final prayer in want.difference(have)) {
          await txn.insert(
            'qaza_missed',
            {'date': day.date, 'prayer': prayer},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          touched = true;
        }
        for (final prayer in have.difference(want)) {
          await txn.delete('qaza_missed',
              where: 'date = ? AND prayer = ?',
              whereArgs: [day.date, prayer]);
          touched = true;
        }
      }
      return touched;
    });
    if (changed) _bump();
    return changed;
  }

  /// prayer → dates the tracker has recorded as missed. Debug/support aid.
  static Future<Map<String, int>> missedCountByPrayer() async {
    final db = await AppDb.get();
    return _missedCounts(db);
  }

  /// (total owed, total repaid) across every prayer.
  static Future<(int total, int repaid)> totals() async {
    final rows = await state();
    var owed = 0;
    var repaid = 0;
    for (final r in rows) {
      owed += r.owed;
      repaid += r.repaid;
    }
    return (owed, repaid);
  }
}
