package com.anees.sukoon

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Two MethodChannels plus one EventChannel — keep names in sync with
 * lib/constants.dart (Channels.dnd / Channels.alarms / Channels.compass) and
 * the wrappers in lib/native/ and lib/qibla/.
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "SukoonDnd"
        private const val REQ_POST_NOTIFICATIONS = 100
    }

    /**
     * Held so [onDestroy] can unregister the sensor listener.
     *
     * Dart cancels the stream when the qibla tab goes offscreen or the app is
     * backgrounded, and that path runs [SukoonCompass.onCancel]. An Activity
     * destroyed while the tab is still open never gets it — and a listener left
     * registered with SensorManager keeps a reference to the Activity that
     * created it, so the whole Activity leaks.
     */
    private var compass: SukoonCompass? = null

    /** Held until the POST_NOTIFICATIONS system dialog returns a result. */
    private var pendingNotifResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        DndController.ensureChannels(this)

        val compassHandler = SukoonCompass(this)
        compass = compassHandler
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "sukoon/compass")
            .setStreamHandler(compassHandler)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sukoon/dnd")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getStatus" -> result.success(buildStatus())
                    "isPolicyAccessGranted" ->
                        result.success(DndController.isPolicyAccessGranted(this))
                    "openPolicyAccessSettings" -> {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                            )
                        } catch (_: Exception) {
                            openAppDetailsSettings()
                        }
                        result.success(null)
                    }
                    "enableSilence" -> {
                        val minutes = call.argument<Int>("minutes") ?: 20
                        result.success(DndController.enableSilence(this, minutes))
                    }
                    "restoreRinger" -> {
                        DndController.restoreRinger(this)
                        result.success(null)
                    }
                    "requestPostNotifications" -> {
                        requestPostNotifications(result)
                    }
                    "openNotificationSettings" -> {
                        openNotificationSettings()
                        result.success(null)
                    }
                    "openAppSettings" -> {
                        openAppDetailsSettings()
                        result.success(null)
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        requestBatteryExemption()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sukoon/alarms")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canScheduleExact" ->
                        result.success(PrayerAlarmScheduler.canScheduleExact(this))
                    "requestExactAlarmAccess" -> {
                        requestExactAlarmAccess()
                        result.success(null)
                    }
                    "syncSchedule" -> {
                        val json = call.argument<String>("json") ?: "{}"
                        PrayerAlarmScheduler.syncSchedule(this, json)
                        result.success(null)
                    }
                    "startManualSilence" -> {
                        val minutes = call.argument<Int>("minutes") ?: 20
                        result.success(
                            PrayerAlarmScheduler.startManualSilence(this, minutes)
                        )
                    }
                    "cancelManualSilence" -> {
                        PrayerAlarmScheduler.cancelManualSilence(this)
                        result.success(null)
                    }
                    "cancelAll" -> {
                        PrayerAlarmScheduler.cancelAllAndRestore(this)
                        result.success(null)
                    }
                    // Raw JSON string rather than a decoded list: the codec stays
                    // trivial and Dart already parses the payload it writes.
                    "drainPendingOffsets" -> {
                        val json = NativeState.pendingOffsets(this)
                        NativeState.clearPendingOffsets(this)
                        result.success(json)
                    }
                    "drainPendingLogs" -> {
                        val json = NativeState.pendingLogs(this)
                        NativeState.clearPendingLogs(this)
                        result.success(json)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Last line of defence against a stranded silence session.
     *
     * If the restore alarm was dropped — app update, force-stop, an OEM battery
     * manager, exact-alarm access revoked — opening the app un-silences the
     * phone rather than showing a status card that claims nothing is running.
     */
    override fun onResume() {
        super.onResume()
        DndController.restoreIfLapsed(this)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            Log.i(TAG, "POST_NOTIFICATIONS result granted=$granted")
            pendingNotifResult?.success(granted)
            pendingNotifResult = null
        }
    }

    override fun onDestroy() {
        pendingNotifResult?.success(false)
        pendingNotifResult = null
        compass?.dispose()
        compass = null
        super.onDestroy()
    }

    private fun buildStatus(): Map<String, Any> {
        val end = NativeState.sessionEnd(this)
        val active = NativeState.sessionActive(this) &&
            end > System.currentTimeMillis()
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        return mapOf(
            "policyGranted" to DndController.isPolicyAccessGranted(this),
            "exactAllowed" to PrayerAlarmScheduler.canScheduleExact(this),
            "batteryExempt" to pm.isIgnoringBatteryOptimizations(packageName),
            "notifGranted" to areNotificationsAllowed(),
            "sessionActive" to active,
            "sessionEnd" to end,
        )
    }

    private fun areNotificationsAllowed(): Boolean =
        NotificationManagerCompat.from(this).areNotificationsEnabled()

    private fun requestPostNotifications(result: MethodChannel.Result) {
        val compat = NotificationManagerCompat.from(this)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            // Below Android 13 there is no runtime permission; if notifications
            // were blocked at app level, only system settings can undo it.
            if (!compat.areNotificationsEnabled()) {
                openNotificationSettings()
                result.success(false)
            } else {
                result.success(true)
            }
            return
        }
        if (ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(compat.areNotificationsEnabled())
            return
        }
        // Permanently denied ("don't ask again"): the system dialog will not
        // show, so send the user straight to the app's notification settings.
        if (NativeState.notifPermissionAsked(this) &&
            !ActivityCompat.shouldShowRequestPermissionRationale(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            )
        ) {
            Log.i(TAG, "POST_NOTIFICATIONS permanently denied; opening settings")
            openNotificationSettings()
            result.success(false)
            return
        }
        NativeState.setNotifPermissionAsked(this)
        pendingNotifResult?.success(false)
        pendingNotifResult = result
        try {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                REQ_POST_NOTIFICATIONS,
            )
        } catch (e: Exception) {
            Log.w(TAG, "requestPermissions failed", e)
            pendingNotifResult = null
            openNotificationSettings()
            result.success(false)
        }
    }

    private fun openNotificationSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            openAppDetailsSettings()
            return
        }
        try {
            startActivity(
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            )
        } catch (_: Exception) {
            openAppDetailsSettings()
        }
    }

    private fun openAppDetailsSettings() {
        try {
            startActivity(
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.parse("package:$packageName"),
                )
            )
        } catch (_: Exception) {
        }
    }

    private fun requestBatteryExemption() {
        try {
            startActivity(
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                    .setData(Uri.parse("package:$packageName"))
            )
        } catch (_: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
            } catch (_: Exception) {
                openAppDetailsSettings()
            }
        }
    }

    private fun requestExactAlarmAccess() {
        if (Build.VERSION.SDK_INT < 31) return
        val candidates = listOf(
            Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
                .setData(Uri.parse("package:$packageName")),
            Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.parse("package:$packageName")),
        )
        for (intent in candidates) {
            try {
                startActivity(intent)
                return
            } catch (_: Exception) {
                // Try the next, less specific settings screen.
            }
        }
    }
}
