import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:sukoon/constants.dart';
import 'package:sukoon/data/pending_log.dart';

/// Dart wrapper for MethodChannel "sukoon/alarms".
/// Never throws to the UI — failures degrade to safe defaults.
class AlarmsChannel {
  AlarmsChannel._();

  static const _ch = MethodChannel(Channels.alarms);

  /// AlarmManager.canScheduleExactAlarms() (true below API 31).
  static Future<bool> canScheduleExact() async {
    try {
      return await _ch.invokeMethod<bool>('canScheduleExact') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system "Alarms & reminders" special-access page.
  static Future<void> requestExactAlarmAccess() async {
    try {
      await _ch.invokeMethod<void>('requestExactAlarmAccess');
    } catch (_) {}
  }

  /// Stores the payload JSON natively and (re)schedules every alarm.
  /// See lib/prayer/schedule_payload.dart for the shape.
  static Future<void> syncSchedule(String json) async {
    try {
      await _ch.invokeMethod<void>('syncSchedule', {'json': json});
    } catch (_) {}
  }

  /// Masjid Mode: silence NOW for [minutes] via the native pipeline.
  /// Returns false when DND access is denied.
  static Future<bool> startManualSilence(int minutes) async {
    try {
      return await _ch.invokeMethod<bool>(
              'startManualSilence', {'minutes': minutes}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Cancels a running Masjid Mode session and restores the ringer.
  static Future<void> cancelManualSilence() async {
    try {
      await _ch.invokeMethod<void>('cancelManualSilence');
    } catch (_) {}
  }

  /// Master switch OFF: cancel everything; restore ringer if silenced.
  static Future<void> cancelAll() async {
    try {
      await _ch.invokeMethod<void>('cancelAll');
    } catch (_) {}
  }

  /// Jamat delays the user asked for by tapping "+15m"/"+30m" on the silence
  /// notification while the app was closed, totalled per prayer key.
  ///
  /// Drains the native queue: the receiver cannot write these into Flutter's
  /// prefs itself (Dart caches them in memory, and the receiver cannot see the
  /// *effective* offset), so it queues them for [ScheduleSync] to apply.
  static Future<Map<String, int>> drainPendingOffsets() async {
    try {
      final raw = await _ch.invokeMethod<String>('drainPendingOffsets');
      if (raw == null || raw.isEmpty) return const {};
      final list = jsonDecode(raw);
      if (list is! List) return const {};
      final out = <String, int>{};
      for (final e in list) {
        if (e is! Map) continue;
        final prayer = e['prayer'];
        final delay = e['delay'];
        if (prayer is! String || prayer.isEmpty) continue;
        if (delay is! int || delay <= 0) continue;
        out[prayer] = (out[prayer] ?? 0) + delay;
      }
      return out;
    } catch (_) {
      return const {};
    }
  }

  /// Quick "Prayed"/"Jama'at" taps made on a log-reminder notification while the
  /// app was closed.
  ///
  /// Drains the native queue — the receiver has no Flutter engine and therefore
  /// no sqflite, so it can only park the tap and let Dart write the row. See
  /// lib/data/pending_log.dart for the shape and the validation.
  static Future<List<PendingLog>> drainPendingLogs() async {
    try {
      return parsePendingLogs(
          await _ch.invokeMethod<String>('drainPendingLogs'));
    } catch (_) {
      return const [];
    }
  }
}
