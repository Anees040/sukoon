package com.anees.sukoon

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * Owns the Do-Not-Disturb switch and both notification channels.
 *
 * Design (deviation log in docs/PROJECT_STATE.md): we use
 * INTERRUPTION_FILTER_ALARMS with save/restore of the user's previous
 * filter — simpler and more predictable across OEM skins than mutating
 * the user's PRIORITY policy.
 *
 * Invariants:
 * - The user's own filter is saved only when NO session is active, so an
 *   overlapping prayer never overwrites it with our ALARMS filter.
 * - restoreRinger() is idempotent and safe to call blind (End-now taps,
 *   boot cleanup, master-off).
 */
object DndController {
    const val CHANNEL_SILENCE = "silence_status"
    const val CHANNEL_REMINDERS = "reminders"

    /**
     * Separate channel for the "did you pray X?" cards so a user who finds them
     * too chatty can mute exactly those from system settings without losing the
     * silence status card or the nightly reminder.
     */
    const val CHANNEL_LOG = "log_prayers"

    const val NOTIF_ID_SILENCE = 1001
    const val NOTIF_ID_REMINDER = 1002
    const val NOTIF_ID_PRE_AZAN = 1003
    const val NOTIF_ID_NIGHT_LOG = 1004

    /** Per-prayer log cards: 1100 + index in [FIVE], so each stands alone. */
    const val NOTIF_ID_LOG_BASE = 1100

    /** Must match PrayerKeys.five in lib/constants.dart, in order. */
    val FIVE = listOf("fajr", "zuhr", "asr", "maghrib", "isha")

    const val ACTION_END_NOW = "com.anees.sukoon.END_NOW"

    private const val TAG = "SukoonDnd"

    private fun nm(ctx: Context): NotificationManager =
        ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    fun isPolicyAccessGranted(ctx: Context): Boolean =
        nm(ctx).isNotificationPolicyAccessGranted

    fun enableSilence(ctx: Context, minutes: Int): Boolean =
        enableSilenceUntil(ctx, System.currentTimeMillis() + minutes * 60_000L)

    /** Switch to alarms-only DND until [endMillis]. Returns false when the
     *  window already passed or DND access is missing. */
    fun enableSilenceUntil(ctx: Context, endMillis: Long): Boolean {
        if (endMillis <= System.currentTimeMillis()) return false
        if (!isPolicyAccessGranted(ctx)) {
            Log.w(TAG, "DND access missing; cannot silence until $endMillis")
            return false
        }
        val manager = nm(ctx)

        // An overlapping session may already end later; never shorten it.
        val effectiveEnd = if (NativeState.sessionActive(ctx)) {
            maxOf(endMillis, NativeState.sessionEnd(ctx))
        } else {
            // Remember the user's EXACT current filter (ALL, PRIORITY, ALARMS,
            // TOTAL_SILENCE) so restore puts the phone back how we found it.
            val current = manager.currentInterruptionFilter
            val saved = if (current == NotificationManager.INTERRUPTION_FILTER_UNKNOWN) {
                NotificationManager.INTERRUPTION_FILTER_ALL
            } else {
                current
            }
            NativeState.setSavedFilter(ctx, saved)
            endMillis
        }

        return try {
            manager.setInterruptionFilter(
                NotificationManager.INTERRUPTION_FILTER_ALARMS
            )
            NativeState.setSession(ctx, true, effectiveEnd)
            // Arm the undo in the same breath as the do. Every path that
            // silences the phone therefore has an alarm that un-silences it —
            // azan, Masjid Mode, a "+15m" re-silence, a direct Dart call.
            PrayerAlarmScheduler.armSessionRestore(ctx, effectiveEnd)
            val applied = manager.currentInterruptionFilter ==
                NotificationManager.INTERRUPTION_FILTER_ALARMS
            Log.i(
                TAG,
                "silence ON until=$effectiveEnd saved=${NativeState.savedFilter(ctx)} applied=$applied",
            )
            true
        } catch (e: SecurityException) {
            Log.w(TAG, "setInterruptionFilter denied", e)
            false
        }
    }

    /**
     * Put the ringer back how we found it. Idempotent.
     *
     * [force] is only for boot recovery, where the OS has already reset DND and
     * the "current filter" guard cannot tell that from a manual change.
     */
    fun restoreRinger(ctx: Context, force: Boolean = false) {
        NotificationManagerCompat.from(ctx).cancel(NOTIF_ID_SILENCE)
        // Unconditional: a stale session-end alarm should never outlive the
        // session, and cancelling one that isn't there costs nothing.
        PrayerAlarmScheduler.cancelSessionRestore(ctx)
        if (!NativeState.sessionActive(ctx)) return
        val saved = NativeState.savedFilter(ctx)
        if (saved > 0 && isPolicyAccessGranted(ctx)) {
            val manager = nm(ctx)
            val current = manager.currentInterruptionFilter
            // Only undo our own ALARMS filter. If the user or the system changed
            // DND mid-session, respect that choice instead of clobbering it.
            if (force || current == NotificationManager.INTERRUPTION_FILTER_ALARMS) {
                try {
                    manager.setInterruptionFilter(saved)
                    Log.i(TAG, "silence OFF -> filter=$saved (was=$current)")
                } catch (e: SecurityException) {
                    Log.w(TAG, "restore denied", e)
                }
            } else {
                Log.i(TAG, "silence OFF -> kept filter=$current (saved=$saved)")
            }
        } else {
            Log.i(TAG, "silence OFF -> nothing to restore (saved=$saved)")
        }
        NativeState.setSavedFilter(ctx, -1)
        NativeState.setSession(ctx, false, -1L)
    }

    /**
     * Watchdog: end a session whose restore never happened.
     *
     * Alarms are dropped when the app is updated or force-stopped, OEM battery
     * managers cull them, and exact-alarm access can be revoked mid-session. Any
     * of those left the phone in DND with nothing left to switch it back — "it
     * didn't get back to normal after the silent time passed". Called from
     * MainActivity.onResume, from a late-firing prayer alarm, and (via
     * scheduleAll) on boot, clock change and app update.
     *
     * Only ever touches a session we started: no session, no action — a user who
     * turned DND on themselves is left alone.
     */
    fun restoreIfLapsed(ctx: Context) {
        if (!NativeState.sessionActive(ctx)) return
        if (NativeState.sessionEnd(ctx) > System.currentTimeMillis()) return
        restoreRinger(ctx)
    }

    /**
     * Boot-time heal: a reboot can reset DND to ALL while our session is still
     * inside its window. Re-apply ALARMS and re-arm the restore alarm.
     */
    fun reapplySilenceIfActive(ctx: Context) {
        if (!NativeState.sessionActive(ctx)) return
        val end = NativeState.sessionEnd(ctx)
        if (end <= System.currentTimeMillis()) {
            restoreRinger(ctx, force = true)
            return
        }
        if (!isPolicyAccessGranted(ctx)) {
            Log.w(TAG, "boot reapply skipped: DND access missing")
            return
        }
        val manager = nm(ctx)
        if (manager.currentInterruptionFilter !=
            NotificationManager.INTERRUPTION_FILTER_ALARMS
        ) {
            try {
                manager.setInterruptionFilter(
                    NotificationManager.INTERRUPTION_FILTER_ALARMS
                )
                Log.i(TAG, "boot reapply -> ALARMS until $end")
            } catch (e: SecurityException) {
                Log.w(TAG, "boot reapply denied", e)
            }
        }
        PrayerAlarmScheduler.armSessionRestore(ctx, end)
    }

    // ---- notifications ----

    fun ensureChannels(ctx: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val manager = nm(ctx)
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_SILENCE,
                "Silence status",
                NotificationManager.IMPORTANCE_LOW,
            ).apply { setShowBadge(false) }
        )
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_REMINDERS,
                "Reminders",
                NotificationManager.IMPORTANCE_DEFAULT,
            )
        )
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_LOG,
                "Namaz log reminders",
                NotificationManager.IMPORTANCE_DEFAULT,
            )
        )
    }

    private fun notifySafe(ctx: Context, id: Int, n: android.app.Notification) {
        ensureChannels(ctx)
        val compat = NotificationManagerCompat.from(ctx)
        if (!compat.areNotificationsEnabled()) {
            Log.w(TAG, "notification $id dropped: notifications disabled")
            return
        }
        try {
            compat.notify(id, n)
            Log.i(TAG, "notification $id posted")
        } catch (e: SecurityException) {
            Log.w(TAG, "notification $id denied", e)
        }
    }

    /** Ongoing low-priority status card with an \"End now\" action. */
    fun showSilenceNotification(
        ctx: Context,
        title: String,
        body: String,
        endLabel: String,
        prayerKey: String? = null,
        delay15Label: String = "+15m",
        delay30Label: String = "+30m",
        silenceMs: Long = 0L,
    ) {
        ensureChannels(ctx)
        val endPi = PendingIntent.getBroadcast(
            ctx,
            3100,
            Intent(ctx, RestoreRingerReceiver::class.java).setAction(ACTION_END_NOW),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val openPi = PendingIntent.getActivity(
            ctx,
            3101,
            Intent(ctx, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = NotificationCompat.Builder(ctx, CHANNEL_SILENCE)
            .setSmallIcon(R.drawable.ic_stat_sukoon)
            .setContentTitle(title)
            .setContentText(body)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openPi)
            .addAction(0, endLabel, endPi)
            .setPriority(NotificationCompat.PRIORITY_LOW)

        // Offered only when the window length is known — a delayed re-silence
        // must not guess how long to stay quiet (it used to assume 30 minutes).
        // Request codes 3115/3130 are shared across prayers on purpose: only one
        // silence card can exist at a time (NOTIF_ID_SILENCE), and
        // FLAG_UPDATE_CURRENT refreshes the extras with each new one.
        if (!prayerKey.isNullOrEmpty() && silenceMs > 0L) {
            val delayIntent = { minutes: Int ->
                Intent(ctx, DelayJamatReceiver::class.java)
                    .putExtra("prayer", prayerKey)
                    .putExtra("delay", minutes)
                    .putExtra("silenceMs", silenceMs)
                    .putExtra("title", title)
                    .putExtra("endLabel", endLabel)
            }
            val delay15Pi = PendingIntent.getBroadcast(
                ctx, 3115, delayIntent(15),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val delay30Pi = PendingIntent.getBroadcast(
                ctx, 3130, delayIntent(30),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            builder.addAction(0, delay15Label, delay15Pi)
            builder.addAction(0, delay30Label, delay30Pi)
        }

        notifySafe(ctx, NOTIF_ID_SILENCE, builder.build())
    }

    /** One-shot reminder / pre-azan heads-up. */
    fun showReminderNotification(ctx: Context, title: String, body: String, id: Int) {
        ensureChannels(ctx)
        val openPi = PendingIntent.getActivity(
            ctx,
            3102,
            Intent(ctx, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val n = NotificationCompat.Builder(ctx, CHANNEL_REMINDERS)
            .setSmallIcon(R.drawable.ic_stat_sukoon)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setContentIntent(openPi)
            .setDefaults(NotificationCompat.DEFAULT_ALL)
            .build()
        notifySafe(ctx, id, n)
    }

    /**
     * "Did you pray Asr?" with two one-tap answers.
     *
     * There is deliberately no "Missed" button. Auto-miss already handles the
     * negative case — if nothing is tapped, the prayer lapses into a miss on its
     * own — so a button whose only job is to say "no, I didn't pray" would put a
     * shaming choice on the lock screen for nothing.
     *
     * [date] rides along in the extras so a tap two days later still writes the
     * right tracker row, and there is no timeout: a card answered late is still
     * answered correctly.
     */
    fun showLogNotification(
        ctx: Context,
        prayer: String,
        date: String,
        title: String,
        body: String,
        prayedLabel: String,
        jamaatLabel: String,
        savedLabel: String,
    ) {
        val idx = FIVE.indexOf(prayer)
        if (idx < 0) return
        ensureChannels(ctx)

        // Codes are namespaced per prayer so two open cards never share (and
        // therefore never overwrite) each other's extras.
        val base = 3200 + idx * 4
        val quickPi = { code: Int, status: String ->
            PendingIntent.getBroadcast(
                ctx,
                code,
                Intent(ctx, QuickLogReceiver::class.java)
                    .putExtra("prayer", prayer)
                    .putExtra("date", date)
                    .putExtra("status", status)
                    .putExtra("title", title)
                    .putExtra("savedLabel", savedLabel),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        val openPi = PendingIntent.getActivity(
            ctx,
            base + 2,
            Intent(ctx, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val n = NotificationCompat.Builder(ctx, CHANNEL_LOG)
            .setSmallIcon(R.drawable.ic_stat_sukoon)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setContentIntent(openPi)
            .setDefaults(NotificationCompat.DEFAULT_ALL)
            .addAction(0, prayedLabel, quickPi(base, "prayed"))
            .addAction(0, jamaatLabel, quickPi(base + 1, "jamaat"))
            .build()
        notifySafe(ctx, NOTIF_ID_LOG_BASE + idx, n)
    }

    /**
     * Replaces a log card with a "Saved ✓" line instead of dismissing it, so the
     * tap visibly did something. [NotificationCompat.setOnlyAlertOnce] keeps this
     * silent — the same id has already alerted once.
     */
    fun confirmLog(ctx: Context, prayer: String, title: String, savedLabel: String) {
        val idx = FIVE.indexOf(prayer)
        if (idx < 0) return
        ensureChannels(ctx)
        val n = NotificationCompat.Builder(ctx, CHANNEL_LOG)
            .setSmallIcon(R.drawable.ic_stat_sukoon)
            .setContentTitle(title)
            .setContentText(savedLabel)
            .setOnlyAlertOnce(true)
            .setAutoCancel(true)
            .setTimeoutAfter(8_000L)
            .build()
        notifySafe(ctx, NOTIF_ID_LOG_BASE + idx, n)
    }
}
