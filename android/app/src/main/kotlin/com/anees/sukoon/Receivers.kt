package com.anees.sukoon

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

private const val TAG = "SukoonAlarm"
private const val ACTION_EXACT_ALARM_PERMISSION =
    "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED"

/**
 * All five receivers. Pure Kotlin — they must never spin up a Flutter
 * engine (cold-start would blow past the broadcast time budget and the
 * battery budget). Everything they need arrives in intent extras or
 * NativeState.
 */

/** Azan time: silence the phone, optionally show the status card. */
class PrayerAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val ctx = context.applicationContext
        val end = intent.getLongExtra("end", -1L)
        val now = System.currentTimeMillis()
        if (end <= now) {
            // Fired too late to be worth silencing (Doze, OEM alarm cull). Take
            // the chance to check nothing was left silenced.
            Log.w(
                TAG,
                "prayer alarm late: ${intent.getStringExtra("prayer")} lateBy=${now - end}ms",
            )
            DndController.restoreIfLapsed(ctx)
            return
        }
        if (!DndController.enableSilenceUntil(ctx, end)) {
            Log.w(
                TAG,
                "prayer alarm could not silence ${intent.getStringExtra("prayer")}; DND access missing?",
            )
            return
        }
        Log.i(
            TAG,
            "prayer alarm silenced ${intent.getStringExtra("prayer")} until=$end",
        )
        if (intent.getBooleanExtra("notif", true)) {
            DndController.showSilenceNotification(
                ctx,
                intent.getStringExtra("title") ?: "Sukoon",
                intent.getStringExtra("body") ?: "",
                intent.getStringExtra("endLabel") ?: "End now",
                intent.getStringExtra("prayer"),
                intent.getStringExtra("delay15Label") ?: "+15m",
                intent.getStringExtra("delay30Label") ?: "+30m",
                intent.getLongExtra("silenceMs", 0L),
            )
        }
    }
}

/**
 * "+15m" / "+30m" on the silence card: jamat has not started yet.
 *
 * Un-silences now, queues the delay for Dart to learn from, and arms one delayed
 * re-silence as long as the window just dismissed.
 *
 * Both halves of this used to be broken. The re-silence went straight to
 * AlarmManager with a hardcoded 30-minute window and **no restore alarm at
 * all** \u2014 so the phone silenced itself again and stayed that way until some
 * later prayer's window happened to close. That is the reported "it didn't get
 * back to normal after the silent time passed". And the learned offset was
 * written into Flutter's own SharedPreferences from here, where Dart cannot see
 * it (it caches those values in memory) and where the missing-value default of
 * 0 meant "+15" wrote 15 over a real 50-minute Fajr offset. Now the re-silence
 * goes through [PrayerAlarmScheduler.armDelayedSilence] \u2192 enableSilenceUntil,
 * which arms its own restore, and the delay is queued for ScheduleSync to fold
 * into the user's actual setting.
 */
class DelayJamatReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val ctx = context.applicationContext
        val delayMins = intent.getIntExtra("delay", 15)

        // The user tapped this because jamat has not started \u2014 give the ringer
        // back right now.
        DndController.restoreRinger(ctx)

        intent.getStringExtra("prayer")?.let {
            NativeState.appendPendingOffset(ctx, it, delayMins)
        }

        PrayerAlarmScheduler.armDelayedSilence(
            ctx,
            delayMinutes = delayMins,
            silenceMs = intent.getLongExtra("silenceMs", 0L),
            title = intent.getStringExtra("title") ?: "Sukoon",
            endLabel = intent.getStringExtra("endLabel") ?: "End now",
            notif = intent.getBooleanExtra("notif", true),
        )
    }
}

/**
 * Window end, session end, or an End-now tap: put the ringer back.
 *
 * A window restore carries [PrayerAlarmScheduler.EXTRA_FOR_END] and only acts on
 * the session it was armed for. Without that check it could cut short a *later*
 * session: a "+15m" re-silence begins at exactly the moment the dismissed
 * window was due to end, both alarms fire in the same instant, and broadcast
 * order is not guaranteed — so the phone could un-silence the second it went
 * quiet, making "+15m" look like it did nothing.
 *
 * The session-end alarm and the End-now tap carry no extra, so they always act.
 */
class RestoreRingerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val ctx = context.applicationContext
        val forEnd = intent.getLongExtra(PrayerAlarmScheduler.EXTRA_FOR_END, -1L)
        if (forEnd > 0L && NativeState.sessionActive(ctx)) {
            val end = NativeState.sessionEnd(ctx)
            if (end > forEnd + PrayerAlarmScheduler.RESTORE_SLACK_MS) return
        }
        DndController.restoreRinger(ctx)
    }
}

/** Nightly qaza reminder and pre-azan heads-up (extras carry the text). */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val ctx = context.applicationContext
        val title = intent.getStringExtra("title") ?: return
        val body = intent.getStringExtra("body") ?: ""
        val id = intent.getIntExtra("id", DndController.NOTIF_ID_REMINDER)
        DndController.showReminderNotification(ctx, title, body, id)
    }
}

/**
 * Reboot or app update wipes AlarmManager — re-arm everything from stored JSON.
 *
 * MY_PACKAGE_REPLACED matters as much as boot: installing a new build drops
 * every alarm this app owns, so each closed-test update silently stopped the
 * silencing (and stranded any running session) until the user next opened the
 * app. [PrayerAlarmScheduler.scheduleAll] also finishes or re-arms an
 * interrupted session.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == "android.intent.action.QUICKBOOT_POWERON"
        ) {
            // A reboot wipes AlarmManager and usually resets DND to ALL.
            PrayerAlarmScheduler.rescheduleAfterBoot(
                context.applicationContext,
                catchUp = true,
                forceRestore = true,
            )
            DndController.reapplySilenceIfActive(context.applicationContext)
            return
        }
        if (action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            PrayerAlarmScheduler.rescheduleAfterBoot(context.applicationContext)
        }
    }
}

/**
 * Android 12+ broadcasts this when the user grants "Alarms & reminders".
 * Re-arm immediately so the next silence becomes exact without reopening the app.
 */
class ExactAlarmPermissionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_EXACT_ALARM_PERMISSION) return
        Log.i(TAG, "exact alarm permission granted; re-arming")
        PrayerAlarmScheduler.rescheduleAfterBoot(context.applicationContext)
    }
}

/**
 * Timezone/clock change: stored epochs stay correct for the location, but
 * AlarmManager RTC alarms should be re-armed. (Dart recomputes times from
 * coordinates on next app open — v0 limitation, documented.)
 */
class TimezoneChangedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_TIMEZONE_CHANGED &&
            action != Intent.ACTION_TIME_CHANGED
        ) {
            return
        }
        PrayerAlarmScheduler.rescheduleAfterBoot(
            context.applicationContext,
            catchUp = true,
        )
    }
}

/** "Did you pray X?" — the nudge that keeps the tracker honest. */
class LogReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val ctx = context.applicationContext
        val prayer = intent.getStringExtra("prayer") ?: return
        val date = intent.getStringExtra("date") ?: return
        val title = intent.getStringExtra("title") ?: return
        DndController.showLogNotification(
            ctx,
            prayer = prayer,
            date = date,
            title = title,
            body = intent.getStringExtra("body") ?: "",
            prayedLabel = intent.getStringExtra("prayedLabel") ?: "Prayed",
            jamaatLabel = intent.getStringExtra("jamaatLabel") ?: "Jama'at",
            savedLabel = intent.getStringExtra("savedLabel") ?: "Saved",
        )
    }
}

/**
 * "Prayed" / "Jama'at" tapped on a log card.
 *
 * The tracker lives in sqflite and there is no Flutter engine here, so the tap is
 * parked in native state and applied on the next app open — before the auto-miss
 * sweep, so a prayer logged from the lock screen is never counted as qaza. The
 * card is replaced with a "saved" line rather than just dismissed, so the tap
 * visibly did something.
 */
class QuickLogReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val ctx = context.applicationContext
        val prayer = intent.getStringExtra("prayer") ?: return
        val date = intent.getStringExtra("date") ?: return
        val status = intent.getStringExtra("status") ?: return
        NativeState.appendPendingLog(ctx, date, prayer, status)
        DndController.confirmLog(
            ctx,
            prayer,
            intent.getStringExtra("title") ?: "Sukoon",
            intent.getStringExtra("savedLabel") ?: "Saved",
        )
    }
}

/**
 * Just after midnight: re-arm the next stretch of the stored month of prayer
 * times, and re-arm this alarm for tomorrow.
 *
 * This is what makes a fixed payload behave like a live schedule — see
 * [PrayerAlarmScheduler.armDailyRoll].
 */
class ScheduleRollReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        PrayerAlarmScheduler.scheduleAll(context.applicationContext)
    }
}
