import 'package:sukoon/data/prayer_log_repository.dart';
import 'package:sukoon/native/alarms_channel.dart';

/// Applies the notification taps that happened while the app was closed.
///
/// Called from [AutoMissService.run] rather than from a screen, so that *every*
/// caller of the sweep — launch, resume, the tracker tab — gets the same
/// ordering guarantee: what the user already told us is written first, and only
/// then does the sweep decide anything was missed.
class PendingLogService {
  PendingLogService._();

  /// Drains the native queue into the tracker. Returns the dates it touched so
  /// the caller can re-derive the qaza ledger for exactly those days.
  ///
  /// Uses [PrayerLogRepository.setStatus], so a tap overrides an earlier `auto`
  /// missed row — that is the whole point: the user did pray, they just told us
  /// late.
  static Future<Set<String>> drain() async {
    final entries = await AlarmsChannel.drainPendingLogs();
    if (entries.isEmpty) return const {};
    final dates = <String>{};
    for (final e in entries) {
      await PrayerLogRepository.setStatus(e.date, e.prayer, e.status);
      dates.add(e.date);
    }
    return dates;
  }
}
