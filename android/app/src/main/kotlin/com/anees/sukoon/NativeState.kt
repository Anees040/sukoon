package com.anees.sukoon

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * Native-side persistent state (SharedPreferences "sukoon_state").
 *
 * Receivers run without a Flutter engine, so everything they need — the
 * schedule payload, the user's pre-silence ringer filter, and the active
 * session — lives here, never in Flutter's own prefs.
 */
object NativeState {
    private const val PREFS = "sukoon_state"
    private const val KEY_SCHEDULE_JSON = "schedule_json"
    private const val KEY_SAVED_FILTER = "saved_filter"
    private const val KEY_SESSION_ACTIVE = "session_active"
    private const val KEY_SESSION_END = "session_end"
    private const val KEY_PENDING_OFFSETS = "pending_offsets"
    private const val KEY_PENDING_LOGS = "pending_logs"
    private const val KEY_NOTIF_ASKED = "notif_perm_asked"

    /** A tap-driven queue can never legitimately get long. */
    private const val MAX_PENDING_OFFSETS = 40

    /**
     * Five prayers a day, and the app is normally opened long before this fills.
     * Ten days of never opening it is the realistic worst case.
     */
    private const val MAX_PENDING_LOGS = 60

    private fun prefs(ctx: Context): SharedPreferences =
        ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun scheduleJson(ctx: Context): String? =
        prefs(ctx).getString(KEY_SCHEDULE_JSON, null)

    fun setScheduleJson(ctx: Context, json: String) {
        prefs(ctx).edit().putString(KEY_SCHEDULE_JSON, json).apply()
    }

    /** Interruption filter to restore after silence; -1 = unknown. */
    fun savedFilter(ctx: Context): Int = prefs(ctx).getInt(KEY_SAVED_FILTER, -1)

    fun setSavedFilter(ctx: Context, filter: Int) {
        prefs(ctx).edit().putInt(KEY_SAVED_FILTER, filter).apply()
    }

    /** True once Android has shown the POST_NOTIFICATIONS dialog at least once. */
    fun notifPermissionAsked(ctx: Context): Boolean =
        prefs(ctx).getBoolean(KEY_NOTIF_ASKED, false)

    fun setNotifPermissionAsked(ctx: Context) {
        prefs(ctx).edit().putBoolean(KEY_NOTIF_ASKED, true).apply()
    }

    fun sessionActive(ctx: Context): Boolean =
        prefs(ctx).getBoolean(KEY_SESSION_ACTIVE, false)

    /** Epoch millis when the running silence session ends; -1 = none. */
    fun sessionEnd(ctx: Context): Long = prefs(ctx).getLong(KEY_SESSION_END, -1L)

    fun setSession(ctx: Context, active: Boolean, endMillis: Long) {
        prefs(ctx).edit()
            .putBoolean(KEY_SESSION_ACTIVE, active)
            .putLong(KEY_SESSION_END, endMillis)
            .apply()
    }

    // ---- pending jamat delays ----

    /**
     * Jamat delays the user asked for by tapping "+15m"/"+30m" on the silence
     * card, waiting for Dart to fold them into its own settings.
     *
     * A receiver must not write Flutter's `FlutterSharedPreferences` directly.
     * Dart holds those values in memory, so a native write stays invisible
     * until the next cold start and is overwritten by the next Dart write. Worse,
     * the receiver cannot see Dart's *effective* offset — `Prefs.jamatOffset`
     * snaps Zuhr/Isha to the next half hour and defaults Fajr to 50 minutes with
     * nothing stored — so "add 15" read 0 and wrote 15, quietly destroying the
     * user's real jamat time. Queue it here; ScheduleSync drains and applies it.
     *
     * Shape: `[{"prayer":"zuhr","delay":15}, ...]`
     */
    fun pendingOffsets(ctx: Context): String =
        prefs(ctx).getString(KEY_PENDING_OFFSETS, "[]") ?: "[]"

    fun appendPendingOffset(ctx: Context, prayer: String, delayMinutes: Int) {
        if (prayer.isEmpty() || delayMinutes <= 0) return
        val arr = try {
            JSONArray(pendingOffsets(ctx))
        } catch (_: Exception) {
            JSONArray()
        }
        if (arr.length() >= MAX_PENDING_OFFSETS) return
        arr.put(JSONObject().put("prayer", prayer).put("delay", delayMinutes))
        prefs(ctx).edit().putString(KEY_PENDING_OFFSETS, arr.toString()).apply()
    }

    fun clearPendingOffsets(ctx: Context) {
        prefs(ctx).edit().remove(KEY_PENDING_OFFSETS).apply()
    }

    // ---- pending prayer logs ----

    /**
     * "Prayed"/"Jama'at" taps made on a log-reminder notification, waiting for
     * Dart to write them into the tracker.
     *
     * Same reason as the offsets above, plus a harder one: the tracker lives in
     * sqflite, and a broadcast receiver has no Flutter engine to reach it
     * through. So the tap is parked here and applied on the next open — before
     * the auto-miss sweep runs, so a prayer the user logged from their lock
     * screen is never counted as qaza.
     *
     * Shape: `[{"date":"2026-08-24","prayer":"asr","status":"jamaat"}, ...]`
     */
    fun pendingLogs(ctx: Context): String =
        prefs(ctx).getString(KEY_PENDING_LOGS, "[]") ?: "[]"

    fun appendPendingLog(ctx: Context, date: String, prayer: String, status: String) {
        if (date.isEmpty() || prayer.isEmpty() || status.isEmpty()) return
        val arr = try {
            JSONArray(pendingLogs(ctx))
        } catch (_: Exception) {
            JSONArray()
        }
        if (arr.length() >= MAX_PENDING_LOGS) return
        arr.put(
            JSONObject()
                .put("date", date)
                .put("prayer", prayer)
                .put("status", status)
        )
        prefs(ctx).edit().putString(KEY_PENDING_LOGS, arr.toString()).apply()
    }

    fun clearPendingLogs(ctx: Context) {
        prefs(ctx).edit().remove(KEY_PENDING_LOGS).apply()
    }
}
