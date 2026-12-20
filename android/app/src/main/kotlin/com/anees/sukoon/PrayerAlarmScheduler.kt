package com.anees.sukoon

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import org.json.JSONObject
import java.text.DateFormat
import java.util.Calendar
import java.util.Date

/**
 * Reads the payload stored by Dart (see lib/prayer/schedule_payload.dart,
 * version 2) and (re)arms every alarm. Runs with no Flutter engine — boot
 * receivers call straight into here.
 *
 * Request codes (stable, cancelled by recreating matching PendingIntents):
 *   1000+i silence starts · 2000+i ringer restores · 3000 manual end (legacy)
 *   3001 session end · 4000 nightly qaza reminder · 4100 nightly schedule roll
 *   4200 nightly log nudge · 5015/5030 delayed re-silence · 6000+i pre-azan
 *   7000+i "did you pray X?" nudges
 *
 * The session-end code is deliberately outside the 2000 block that
 * [cancelScheduledAlarms] sweeps: the alarm that un-silences a *running*
 * session must survive a reschedule, or the phone stays silent. The roll code is
 * outside it for the same reason — it is the heartbeat that keeps the other
 * alarms alive.
 */
object PrayerAlarmScheduler {
    const val ACTION_PRAYER_START = "com.anees.sukoon.PRAYER_START"
    const val ACTION_RESTORE = "com.anees.sukoon.RESTORE"
    const val ACTION_REMINDER = "com.anees.sukoon.REMINDER"
    const val ACTION_LOG_REMINDER = "com.anees.sukoon.LOG_REMINDER"
    const val ACTION_ROLL = "com.anees.sukoon.ROLL"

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
    private const val RC_ROLL = 4100
    private const val RC_NIGHT_LOG = 4200
    private const val RC_RESILENCE_15 = 5015
    private const val RC_RESILENCE_30 = 5030
    private const val RC_PRE_BASE = 6000
    private const val RC_LOG_BASE = 7000

    /**
     * Per-kind cap on armed alarms, and the bound of the cancel sweep.
     *
     * Only `armHorizonHours` of the 30-day payload is ever armed at once — about
     * ten silence windows and ten nudges for a 48-hour window — so this is
     * headroom rather than a limit on how far ahead the app can see.
     */
    private const val MAX_INSTANTS = 50

    /** Just after midnight: no prayer is near, and the new day's times are due. */
    private const val ROLL_HOUR = 0
    private const val ROLL_MINUTE = 5

    private const val DEFAULT_ARM_HORIZON_HOURS = 48

    private const val TAG = "SukoonAlarm"

    private fun am(ctx: Context): AlarmManager =
        ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    fun canScheduleExact(ctx: Context): Boolean =
        if (Build.VERSION.SDK_INT >= 31) am(ctx).canScheduleExactAlarms() else true

    fun syncSchedule(ctx: Context, json: String) {
        NativeState.setScheduleJson(ctx, json)
        scheduleAll(ctx)
        Log.i(TAG, "schedule synced exact=${canScheduleExact(ctx)}")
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
                Log.w(
                    TAG,
                    "exact alarm access missing; inexact fallback at=$atMillis",
                )
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi)
            }
        } catch (e: SecurityException) {
            Log.w(TAG, "exact alarm denied; inexact fallback", e)
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi)
        }
    }

    /**
     * Doze-proof but not exact — for nudges.
     *
     * A "did you pray Asr?" card is useful within a few minutes of its time; it
     * does not need the exact-alarm allowance, which Android rations and the user
     * can revoke. Unlike setInexactRepeating this still fires in Doze, so a
     * nightly reminder cannot drift into the small hours.
     */
    private fun inexact(ctx: Context, atMillis: Long, pi: PendingIntent) {
        am(ctx).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi)
    }

    /** optString on a missing block returns null, on a missing key "". */
    private fun JSONObject?.str(key: String, fallback: String): String {
        val v = this?.optString(key)
        return if (v.isNullOrEmpty()) fallback else v
    }

    /** Next occurrence of hour:minute strictly after [now]. */
    private fun nextDailyAt(hour: Int, minute: Int, now: Long): Long =
        Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= now) add(Calendar.DAY_OF_YEAR, 1)
        }.timeInMillis

    private fun startIntent(ctx: Context) =
        Intent(ctx, PrayerAlarmReceiver::class.java).setAction(ACTION_PRAYER_START)

    private fun restoreIntent(ctx: Context) =
        Intent(ctx, RestoreRingerReceiver::class.java).setAction(ACTION_RESTORE)

    private fun reminderIntent(ctx: Context) =
        Intent(ctx, ReminderReceiver::class.java).setAction(ACTION_REMINDER)

    private fun logIntent(ctx: Context) =
        Intent(ctx, LogReminderReceiver::class.java).setAction(ACTION_LOG_REMINDER)

    private fun rollIntent(ctx: Context) =
        Intent(ctx, ScheduleRollReceiver::class.java).setAction(ACTION_ROLL)

    fun cancelScheduledAlarms(ctx: Context) {
        val manager = am(ctx)
        for (i in 0 until MAX_INSTANTS) {
            manager.cancel(broadcastPi(ctx, RC_START_BASE + i, startIntent(ctx)))
            manager.cancel(broadcastPi(ctx, RC_END_BASE + i, restoreIntent(ctx)))
            manager.cancel(broadcastPi(ctx, RC_PRE_BASE + i, reminderIntent(ctx)))
            manager.cancel(broadcastPi(ctx, RC_LOG_BASE + i, logIntent(ctx)))
        }
        manager.cancel(broadcastPi(ctx, RC_REMINDER, reminderIntent(ctx)))
        manager.cancel(broadcastPi(ctx, RC_NIGHT_LOG, reminderIntent(ctx)))
        // RC_ROLL is NOT swept: it is what re-arms everything above.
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
    private fun reconcileSession(ctx: Context, forceRestore: Boolean = false) {
        if (!NativeState.sessionActive(ctx)) return
        val end = NativeState.sessionEnd(ctx)
        if (end <= System.currentTimeMillis()) {
            DndController.restoreRinger(ctx, force = forceRestore)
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

    fun scheduleAll(
        ctx: Context,
        catchUp: Boolean = false,
        forceRestore: Boolean = false,
    ) {
        cancelScheduledAlarms(ctx)
        try {
            armFromPayload(ctx, catchUp)
        } finally {
            // Always, even when there is no payload or the master switch is off:
            // a phone left silenced must get its ringer back regardless.
            reconcileSession(ctx, forceRestore = forceRestore)
            // And the heartbeat that will do all of this again tomorrow.
            armDailyRoll(ctx)
        }
    }

    /**
     * The heartbeat that makes a stored schedule behave like a live one.
     *
     * Prayer times move by about a minute a day, so a window armed weeks out is
     * wrong by a lot. Instead Dart stores a month of times and this alarm — just
     * after midnight, when no prayer is near — re-arms the next `armHorizonHours`
     * from that store and re-arms itself. The phone therefore silences at
     * *today's* correct time for whichever city the user picked, without the app
     * ever being opened.
     *
     * The horizon is deliberately far longer than the roll period, so one missed
     * roll costs nothing: yesterday's arming already covers today.
     */
    fun armDailyRoll(ctx: Context) {
        inexact(
            ctx,
            nextDailyAt(ROLL_HOUR, ROLL_MINUTE, System.currentTimeMillis()),
            broadcastPi(ctx, RC_ROLL, rollIntent(ctx)),
        )
    }

    private fun armFromPayload(ctx: Context, catchUp: Boolean) {
        val json = NativeState.scheduleJson(ctx) ?: return
        val payload = try {
            JSONObject(json)
        } catch (_: Exception) {
            return
        }
        val now = System.currentTimeMillis()

        // Auto-silent is one feature among several. The tracker nudges and the
        // nightly qaza reminder are not part of it, so they have to survive the
        // master switch being off — this used to return early for all of them,
        // which quietly killed the nightly reminder along with the silencing.
        if (payload.optBoolean("masterEnabled", false)) {
            armSilenceWindows(ctx, payload, now, catchUp)
        }
        armLogReminders(ctx, payload, now)
        armNightLog(ctx, payload, now)
        armQazaReminder(ctx, payload, now)
    }

    /** How far ahead we hand alarms to AlarmManager; the roll extends it. */
    private fun horizonEnd(payload: JSONObject, now: Long): Long {
        val hours = payload
            .optInt("armHorizonHours", DEFAULT_ARM_HORIZON_HOURS)
            .coerceIn(1, 24 * 60)
        return now + hours * 3_600_000L
    }

    private fun armSilenceWindows(
        ctx: Context,
        payload: JSONObject,
        now: Long,
        catchUp: Boolean,
    ) {
        val notifEnabled = payload.optBoolean("notifEnabled", true)
        val preAzanMinutes = payload.optInt("preAzanMinutes", 0)

        val strings = payload.optJSONObject("strings")
        val endNowLabel = strings.str("endNow", "End now")
        val delay15Label = strings.str("delay15", "+15m")
        val delay30Label = strings.str("delay30", "+30m")

        val instants = payload.optJSONArray("instants") ?: return
        val until = horizonEnd(payload, now)

        var idx = 0
        for (i in 0 until instants.length()) {
            if (idx >= MAX_INSTANTS) break
            val inst = instants.optJSONObject(i) ?: continue
            val start = inst.optLong("start", -1L)
            val end = inst.optLong("end", -1L)
            if (end <= now) continue // window fully in the past
            // Instants are sorted ascending, so once one is past the horizon so
            // is every one after it. The nightly roll picks these up.
            if (start > until) break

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
            } else if (catchUp && DndController.enableSilenceUntil(ctx, end)) {
                // Phone was off or just booted inside a prayer window: cover the
                // remainder instead of missing the whole window.
                Log.i(TAG, "catch-up silence until $end")
                if (notifEnabled) {
                    DndController.showSilenceNotification(
                        ctx,
                        inst.optString("notifTitle"),
                        inst.optString("notifBody"),
                        endNowLabel,
                        inst.optString("prayer"),
                        delay15Label,
                        delay30Label,
                        end - start,
                    )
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
    }

    /**
     * "Did you pray X?" a few minutes after each jamat window.
     *
     * Ungated by the master switch on purpose: the tracker is a separate feature
     * from auto-silent, and someone who silences their own phone still wants an
     * accurate qaza count. A v1 payload has no `logReminder` block, so nothing is
     * armed until Dart pushes a v2 one on the next app open.
     */
    private fun armLogReminders(ctx: Context, payload: JSONObject, now: Long) {
        val block = payload.optJSONObject("logReminder") ?: return
        if (!block.optBoolean("enabled", false)) return
        val logs = payload.optJSONArray("logs") ?: return

        val strings = payload.optJSONObject("strings")
        val body = strings.str("logBody", "Tap to log it.")
        val prayedLabel = strings.str("logPrayed", "Prayed")
        val jamaatLabel = strings.str("logJamaat", "Jama'at")
        val savedLabel = strings.str("logSaved", "Saved")
        val until = horizonEnd(payload, now)

        var idx = 0
        for (i in 0 until logs.length()) {
            if (idx >= MAX_INSTANTS) break
            val log = logs.optJSONObject(i) ?: continue
            val at = log.optLong("at", -1L)
            if (at <= now) continue
            if (at > until) break // sorted ascending; the roll picks up the rest
            val li = logIntent(ctx)
                .putExtra("prayer", log.optString("prayer"))
                .putExtra("date", log.optString("date"))
                .putExtra("title", log.optString("title"))
                .putExtra("body", body)
                .putExtra("prayedLabel", prayedLabel)
                .putExtra("jamaatLabel", jamaatLabel)
                .putExtra("savedLabel", savedLabel)
            exactOrBest(ctx, at, broadcastPi(ctx, RC_LOG_BASE + idx, li))
            idx++
        }
    }

    /**
     * The one nudge that keeps working when everything else has run dry: it comes
     * from the payload's own settings rather than from the schedule, so even a
     * phone that has not been opened past the stored horizon still gets asked to
     * log its namaz.
     */
    private fun armNightLog(ctx: Context, payload: JSONObject, now: Long) {
        val block = payload.optJSONObject("nightLog") ?: return
        if (!block.optBoolean("enabled", false)) return
        val ri = reminderIntent(ctx)
            .putExtra("title", block.str("title", "Today's namaz"))
            .putExtra("body", block.str("body", ""))
            .putExtra("id", DndController.NOTIF_ID_NIGHT_LOG)
        exactOrBest(
            ctx,
            nextDailyAt(block.optInt("hour", 21), block.optInt("minute", 45), now),
            broadcastPi(ctx, RC_NIGHT_LOG, ri),
        )
    }

    private fun armQazaReminder(ctx: Context, payload: JSONObject, now: Long) {
        val block = payload.optJSONObject("reminder") ?: return
        if (!block.optBoolean("enabled", false)) return
        val ri = reminderIntent(ctx)
            .putExtra("title", block.str("title", "Qaza reminder"))
            .putExtra("body", block.str("body", ""))
            .putExtra("id", DndController.NOTIF_ID_REMINDER)
        // One-shot, re-armed by the nightly roll and by every app open, rather
        // than setInexactRepeating: repeating alarms are not allowWhileIdle, so
        // in Doze a 9 PM reminder could surface at 2 AM.
        exactOrBest(
            ctx,
            nextDailyAt(block.optInt("hour", 21), block.optInt("minute", 0), now),
            broadcastPi(ctx, RC_REMINDER, ri),
        )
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
        // Make the stored payload agree. Without this, a re-arm from the stale
        // payload — the nightly roll, a reboot, an app update — could silence the
        // phone again after the user switched auto-silent off, if the app died
        // before Dart pushed the updated payload.
        setPayloadMasterEnabled(ctx, false)
        // Keep the heartbeat: the tracker nudges and the nightly reminder are not
        // part of auto-silent and still need re-arming every night. Dart re-pushes
        // immediately after this, which brings them back now rather than at
        // midnight; this is the fallback if that push never happens.
        armDailyRoll(ctx)
    }

    private fun setPayloadMasterEnabled(ctx: Context, enabled: Boolean) {
        val json = NativeState.scheduleJson(ctx) ?: return
        try {
            NativeState.setScheduleJson(
                ctx,
                JSONObject(json).put("masterEnabled", enabled).toString(),
            )
        } catch (_: Exception) {
            // An unparseable payload arms nothing anyway.
        }
    }

    /**
     * After reboot, clock change or app update: re-arm everything.
     * [scheduleAll] also finishes or re-arms an interrupted session.
     */
    fun rescheduleAfterBoot(
        ctx: Context,
        catchUp: Boolean = false,
        forceRestore: Boolean = false,
    ) = scheduleAll(ctx, catchUp, forceRestore)
}
