package com.anees.sukoon

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject
import java.text.DateFormat
import java.util.Calendar
import java.util.Date

/**
 * Reads the payload stored by Dart (see lib/prayer/schedule_payload.dart,
 * version 1) and (re)arms every alarm. Runs with no Flutter engine — boot
 * receivers call straight into here.
 *
 * Request codes (stable, cancelled by recreating matching PendingIntents):
 *   1000+i silence starts · 2000+i ringer restores · 3000 manual end (legacy)
 *   3001 session end · 4000 nightly reminder · 5015/5030 delayed re-silence
 *   6000+i pre-azan heads-ups
 *
 * The session-end code is deliberately outside the 2000 block that
 * [cancelScheduledAlarms] sweeps: the alarm that un-silences a *running*
 * session must survive a reschedule, or the phone stays silent.
 */
object PrayerAlarmScheduler {
    const val ACTION_PRAYER_START = "com.anees.sukoon.PRAYER_START"
    const val ACTION_RESTORE = "com.anees.sukoon.RESTORE"
    const val ACTION_REMINDER = "com.anees.sukoon.REMINDER"

    /**
     * On a window restore: the session end that restore was armed for.
     *
     * Lets [RestoreRingerReceiver] tell "end the window I was armed for" from
     * "end whatever is running now". Absent (or ≤ 0) means unconditional — the
     * End-now tap and the session-end alarm both want that.
     */
    const val EXTRA_FOR_END = "forEnd"

    /** Clock jitter allowance when comparing a restore against the session. */
    const val RESTORE_SLACK_MS = 60_000L

    private const val RC_START_BASE = 1000
    private const val RC_END_BASE = 2000

    /** Older builds armed the Masjid-Mode end here. Cancelled, never armed. */
    private const val RC_MANUAL_END = 3000

    /** The one alarm that ends whatever silence session is running. */
    private const val RC_SESSION_END = 3001
    private const val RC_REMINDER = 4000
    private const val RC_RESILENCE_15 = 5015
    private const val RC_RESILENCE_30 = 5030
    private const val RC_PRE_BASE = 6000

    /** 7 days × 5 prayers = 35; headroom for safety. */
    private const val MAX_INSTANTS = 50

    private fun am(ctx: Context): AlarmManager =
        ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    fun canScheduleExact(ctx: Context): Boolean =
        if (Build.VERSION.SDK_INT >= 31) am(ctx).canScheduleExactAlarms() else true

    fun syncSchedule(ctx: Context, json: String) {
        NativeState.setScheduleJson(ctx, json)
        scheduleAll(ctx)
    }

    // ---- plumbing ----

    private fun broadcastPi(ctx: Context, code: Int, intent: Intent): PendingIntent =
        PendingIntent.getBroadcast(
            ctx,
            code,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    /** Exact when allowed, inexact otherwise — silence a few minutes late
     *  beats no silence at all. */
    private fun exactOrBest(ctx: Context, atMillis: Long, pi: PendingIntent) {
        val manager = am(ctx)
        try {
            if (canScheduleExact(ctx)) {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi)
            } else {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi)
            }
        } catch (_: SecurityException) {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi)
        }
    }

    private fun startIntent(ctx: Context) =
        Intent(ctx, PrayerAlarmReceiver::class.java).setAction(ACTION_PRAYER_START)

    private fun restoreIntent(ctx: Context) =
        Intent(ctx, RestoreRingerReceiver::class.java).setAction(ACTION_RESTORE)

    private fun reminderIntent(ctx: Context) =
        Intent(ctx, ReminderReceiver::class.java).setAction(ACTION_REMINDER)

    fun cancelScheduledAlarms(ctx: Context) {
        val manager = am(ctx)
        for (i in 0 until MAX_INSTANTS) {
            manager.cancel(broadcastPi(ctx, RC_START_BASE + i, startIntent(ctx)))
            manager.cancel(broadcastPi(ctx, RC_END_BASE + i, restoreIntent(ctx)))
            manager.cancel(broadcastPi(ctx, RC_PRE_BASE + i, reminderIntent(ctx)))
        }
        manager.cancel(broadcastPi(ctx, RC_REMINDER, reminderIntent(ctx)))
    }

    // ---- session end: the alarm that un-silences the phone ----

    /**
     * Arm the alarm that ends the running silence session.
     *
     * Called by [DndController.enableSilenceUntil] itself, so *whatever*
     * silenced the phone — an azan alarm, Masjid Mode, a "+15m" re-silence, a
     * Dart call — the alarm that undoes it exists. Restores used to be armed
     * only from payload instants, which meant any silence that did not come from
     * a payload instant had nothing to end it, and the phone stayed quiet until
     * the next prayer's window closed.
     *
     * [RC_SESSION_END] sits outside the block [cancelScheduledAlarms] sweeps, so
     * a reschedule mid-session cannot cancel the way back to normal.
     */
    fun armSessionRestore(ctx: Context, endMillis: Long) {
        exactOrBest(
            ctx,
            endMillis,
            broadcastPi(ctx, RC_SESSION_END, restoreIntent(ctx)),
        )
    }

    fun cancelSessionRestore(ctx: Context) {
        val manager = am(ctx)
        manager.cancel(broadcastPi(ctx, RC_SESSION_END, restoreIntent(ctx)))
        manager.cancel(broadcastPi(ctx, RC_MANUAL_END, restoreIntent(ctx)))
    }

    /**
     * Make the armed alarms agree with the stored session.
     *
     * Runs at the end of every [scheduleAll] — so app open, reboot, clock change
     * and app update all heal a session whose restore alarm went missing. An app
     * update or force-stop drops every alarm, and OEM battery managers cull
     * them; that left the phone in DND with nothing to switch it back, while the
     * app's own status card insisted no session was running.
     */
    private fun reconcileSession(ctx: Context) {
        if (!NativeState.sessionActive(ctx)) return
        val end = NativeState.sessionEnd(ctx)
        if (end <= System.currentTimeMillis()) {
            DndController.restoreRinger(ctx)
        } else {
            armSessionRestore(ctx, end)
        }
    }

    // ---- delayed re-silence ("+15m" / "+30m") ----

    /**
     * Silence again [delayMinutes] from now, for the same length as the window
     * the user just dismissed.
     *
     * Fixed request codes rather than `5000 + minutes`, so [cancelDelayedSilence]
     * can actually reach them: the old code could arm an alarm that the master
     * switch had no way to cancel, which then silenced the phone after the user
     * had turned the whole feature off.
     */
    fun armDelayedSilence(
        ctx: Context,
        delayMinutes: Int,
        silenceMs: Long,
        title: String,
        endLabel: String,
        notif: Boolean,
    ) {
        if (delayMinutes <= 0 || silenceMs <= 0L) return
        val start = System.currentTimeMillis() + delayMinutes * 60_000L
        val si = startIntent(ctx)
            .putExtra("end", start + silenceMs)
            .putExtra("silenceMs", silenceMs)
            .putExtra("title", title)
            .putExtra("body", "")
            .putExtra("notif", notif)
            .putExtra("endLabel", endLabel)
        // No "prayer" extra on purpose: the delayed card carries no +15/+30
        // buttons, so a window cannot be pushed round the clock indefinitely.
        exactOrBest(ctx, start, broadcastPi(ctx, rcForDelay(delayMinutes), si))
    }

    private fun rcForDelay(minutes: Int) =
        if (minutes >= 30) RC_RESILENCE_30 else RC_RESILENCE_15

    fun cancelDelayedSilence(ctx: Context) {
        val manager = am(ctx)
        manager.cancel(broadcastPi(ctx, RC_RESILENCE_15, startIntent(ctx)))
        manager.cancel(broadcastPi(ctx, RC_RESILENCE_30, startIntent(ctx)))
    }

    // ---- the big one ----

    fun scheduleAll(ctx: Context) {
        cancelScheduledAlarms(ctx)
        try {
            armFromPayload(ctx)
        } finally {
            // Always, even when there is no payload or the master switch is off:
            // a phone left silenced must get its ringer back regardless.
            reconcileSession(ctx)
        }
    }

    private fun armFromPayload(ctx: Context) {
        val json = NativeState.scheduleJson(ctx) ?: return
        val payload = try {
            JSONObject(json)
        } catch (_: Exception) {
            return
        }
        if (!payload.optBoolean("masterEnabled", false)) return

        val now = System.currentTimeMillis()
        val notifEnabled = payload.optBoolean("notifEnabled", true)
        val preAzanMinutes = payload.optInt("preAzanMinutes", 0)
        
        val strings = payload.optJSONObject("strings")
        val endNowLabel = strings?.optString("endNow")
            .let { if (it.isNullOrEmpty()) "End now" else it }
        val delay15Label = strings?.optString("delay15")
            .let { if (it.isNullOrEmpty()) "+15m" else it }
        val delay30Label = strings?.optString("delay30")
            .let { if (it.isNullOrEmpty()) "+30m" else it }
            
        val instants = payload.optJSONArray("instants") ?: return

        var idx = 0
        for (i in 0 until instants.length()) {
            if (idx >= MAX_INSTANTS) break
            val inst = instants.optJSONObject(i) ?: continue
            val start = inst.optLong("start", -1L)
            val end = inst.optLong("end", -1L)
            if (end <= now) continue // window fully in the past

            if (start > now) {
                val si = startIntent(ctx)
                    .putExtra("prayer", inst.optString("prayer"))
                    .putExtra("end", end)
                    // Lets the "+15m"/"+30m" actions re-silence for the same
                    // length instead of the old hardcoded 30 minutes.
                    .putExtra("silenceMs", end - start)
                    .putExtra("title", inst.optString("notifTitle"))
                    .putExtra("body", inst.optString("notifBody"))
                    .putExtra("notif", notifEnabled)
                    .putExtra("endLabel", endNowLabel)
                    .putExtra("delay15Label", delay15Label)
                    .putExtra("delay30Label", delay30Label)
                exactOrBest(ctx, start, broadcastPi(ctx, RC_START_BASE + idx, si))

                if (preAzanMinutes > 0 && inst.has("preTitle")) {
                    val preAt = start - preAzanMinutes * 60_000L
                    if (preAt > now) {
                        val pi = reminderIntent(ctx)
                            .putExtra("title", inst.optString("preTitle"))
                            .putExtra("body", inst.optString("preBody"))
                            .putExtra("id", DndController.NOTIF_ID_PRE_AZAN)
                        exactOrBest(ctx, preAt, broadcastPi(ctx, RC_PRE_BASE + idx, pi))
                    }
                }
            }

            // Restore alarm is armed even when start already passed — it is
            // the safety net that un-silences the phone. Tagged with the end it
            // belongs to, so it cannot cut short a *later* session (a "+15m"
            // re-silence starts exactly when this one was due to end).
            exactOrBest(
                ctx,
                end,
                broadcastPi(
                    ctx,
                    RC_END_BASE + idx,
                    restoreIntent(ctx).putExtra(EXTRA_FOR_END, end),
                ),
            )
            idx++
        }

        val reminder = payload.optJSONObject("reminder")
        if (reminder != null && reminder.optBoolean("enabled", false)) {
            val cal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, reminder.optInt("hour", 21))
                set(Calendar.MINUTE, reminder.optInt("minute", 0))
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= now) add(Calendar.DAY_OF_YEAR, 1)
            }
            val ri = reminderIntent(ctx)
                .putExtra("title", reminder.optString("title"))
                .putExtra("body", reminder.optString("body"))
                .putExtra("id", DndController.NOTIF_ID_REMINDER)
            am(ctx).setInexactRepeating(
                AlarmManager.RTC_WAKEUP,
                cal.timeInMillis,
                AlarmManager.INTERVAL_DAY,
                broadcastPi(ctx, RC_REMINDER, ri),
            )
        }
    }

    // ---- masjid mode ----

    fun startManualSilence(ctx: Context, minutes: Int): Boolean {
        val end = System.currentTimeMillis() + minutes * 60_000L
        // enableSilenceUntil arms the session-end restore itself.
        if (!DndController.enableSilenceUntil(ctx, end)) return false

        val endLabel = try {
            NativeState.scheduleJson(ctx)
                ?.let { JSONObject(it).optJSONObject("strings")?.optString("endNow") }
        } catch (_: Exception) {
            null
        }.let { if (it.isNullOrEmpty()) "End now" else it }

        val until = DateFormat.getTimeInstance(DateFormat.SHORT).format(Date(end))
        DndController.showSilenceNotification(ctx, "Sukoon \uD83D\uDD4C", until, endLabel)
        return true
    }

    fun cancelManualSilence(ctx: Context) {
        // restoreRinger cancels the session-end alarm.
        DndController.restoreRinger(ctx)
    }

    /** Master switch off: drop every alarm and un-silence if needed. */
    fun cancelAllAndRestore(ctx: Context) {
        cancelScheduledAlarms(ctx)
        // A pending "+15m" re-silence would otherwise fire after the user turned
        // the feature off.
        cancelDelayedSilence(ctx)
        DndController.restoreRinger(ctx)
    }

    /**
     * After reboot, clock change or app update: re-arm everything.
     * [scheduleAll] also finishes or re-arms an interrupted session.
     */
    fun rescheduleAfterBoot(ctx: Context) = scheduleAll(ctx)
}
