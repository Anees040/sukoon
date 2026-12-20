# SKILL: android_native — DND, alarms, receivers

## The contract (change = version bump both sides)

- Channels: `sukoon/dnd`, `sukoon/alarms`, `sukoon/compass` (MainActivity.kt
  registers all three).
- `sukoon/dnd.requestPostNotifications` returns `bool` and waits for
  `onRequestPermissionsResult`; `openNotificationSettings` and `openAppSettings`
  open the relevant system screens.
- Payload: versioned JSON (`version: 2`) stored in native prefs
  `sukoon_state` → key `schedule_json`. Kotlin receivers parse it with
  org.json — they have NO Flutter engine, so all notification strings are
  pre-localized by Dart inside the payload.
- Native prefs keys: `schedule_json`, `saved_filter`, `session_active`,
  `session_end`, `notif_perm_asked`, `pending_offsets`, `pending_logs`.

## Request-code map (PendingIntents — keep unique, keep stable)

| Range | Purpose |
|---|---|
| 1000+i | silence starts |
| 2000+i | ringer restores |
| 3000 | legacy manual end (cancelled, never armed) |
| 3001 | session end (survives the cancel sweep) |
| 4000 | nightly qaza reminder |
| 4100 | nightly schedule roll (survives the cancel sweep) |
| 4200 | nightly log nudge |
| 5015 / 5030 | +15m / +30m delayed re-silence |
| 6000+i | pre-azan heads-up |
| 7000+i | “did you pray X?” nudges |

## DND invariants (DndController.kt)

- Silence = `INTERRUPTION_FILTER_ALARMS`. Restore = the EXACT SAVED filter
  (`ALL`, `PRIORITY`, `ALARMS`, `TOTAL_SILENCE`; `UNKNOWN` maps to `ALL`).
- Save the user's current filter ONLY when `session_active == false` —
  overlapping sessions must not overwrite the true saved state, and a shorter
  overlapping window must never shorten `session_end`.
- Restore is idempotent: checks `session_active` first; only sets the saved
  filter when the current filter is still our `ALARMS`, unless `force = true`
  is passed by boot recovery.
- Every enable sets `session_end` and arms `RC_SESSION_END`; `BootReceiver`
  re-applies ALARMS while a session is still inside its window
  (`reapplySilenceIfActive`) and force-restores a lapsed session.
- Notification channels: `silence_status` (LOW, ongoing, End-now action),
  `reminders` (DEFAULT) and `log_prayers` (DEFAULT). `ensureChannels` runs at
  startup, in `notifySafe` and before every notification.
- `DndStatus.coreGranted` = DND access + exact alarms + notifications.
- The small icon must be the monochrome `R.drawable.ic_stat_sukoon`
  (`res/raw/keep.xml` keeps it under shrinking).

## Alarm invariants (PrayerAlarmScheduler.kt)

- `exactOrBest`: `setExactAndAllowWhileIdle` when `canScheduleExactAlarms`,
  otherwise log `exact alarm access missing` and fall back to
  `setAndAllowWhileIdle`. Used for silence start/end, pre-azan, delayed
  re-silence, log nudges, night-log and qaza reminders.
- API < 31 → `canScheduleExactAlarms` treated as true.
- Reschedule-all sources: `syncSchedule`, `BOOT_COMPLETED`/quickboot
  (`catchUp = true`, `forceRestore = true`), `MY_PACKAGE_REPLACED`,
  `TIMEZONE_CHANGED`/`TIME_SET` (`catchUp = true`), and
  `ExactAlarmPermissionReceiver` when “Alarms & reminders” is granted.
- `catchUp` silences the remainder of a prayer window when booting or changing
  time inside one; normal reschedules stay future-only from the stored JSON.
- Cancel by recreating the same PendingIntent (FLAG_IMMUTABLE) — request
  codes above must never drift.

## OEM reality (test matrix)

- **Tecno/Infinix (HiOS):** aggressive killer — battery exemption sheet is
  essential; also tell testers: Settings → Battery → App launch → Sukoon →
  Manage manually (allow all).
- **Xiaomi (MIUI):** Autostart permission + “No restrictions” battery.
- **Samsung:** remove from “Sleeping apps”.
Document tester-reported OEM quirks in PROJECT_STATE.md.

## adb cheatsheet (V-2)

```powershell
adb shell dumpsys notification_policy      # current filter
adb shell dumpsys alarm | Select-String sukoon   # scheduled alarms
adb shell am broadcast -a android.intent.action.BOOT_COMPLETED -p com.anees.sukoon  # boot sim (root/debug only)
adb logcat -s SukoonDnd SukoonAlarm        # receiver logs
```

## R8/minify

Release build minifies. Receivers/activities referenced from the manifest
are kept automatically, but if release-mode alarms fail while debug works:
check proguard-rules.pro keeps `com.anees.sukoon.**` receivers and org.json
usage intact before blaming anything else.
