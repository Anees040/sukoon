package com.anees.sukoon

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.view.Surface
import android.view.WindowManager
import io.flutter.plugin.common.EventChannel
import kotlin.math.abs

/**
 * True-north heading from Android's own sensor fusion. Channel name must match
 * Channels.compass in lib/constants.dart.
 *
 * **Why this is native.** `TYPE_ROTATION_VECTOR` is a fused sensor: the platform
 * (usually the sensor hub, sometimes in hardware) combines gyroscope,
 * accelerometer and magnetometer into a drift-free, already tilt-compensated
 * orientation, available at 50 Hz. The v0 draft reimplemented that in Dart from
 * raw accelerometer + magnetometer + gyroscope over `sensors_plus`, which meant
 * three subscriptions, four filters in series, and delivery at
 * `SensorInterval.normalInterval` — 200 ms, 5 Hz. No amount of filter tuning
 * makes a 5 Hz input feel live on a 60–120 Hz display.
 *
 * Two more things only this side can do:
 * - **Declination.** `getOrientation` returns an angle from *magnetic* north,
 *   but `qiblaBearing` is a great-circle bearing from *true* north. Without
 *   [GeomagneticField] the dial is systematically off — about 2° in Pakistan,
 *   which is most of the ±3° alignment window.
 * - **Real accuracy.** `onAccuracyChanged` is the platform telling us the
 *   magnetometer needs a figure-8. The draft inferred it from heading scatter,
 *   which cannot tell an uncalibrated sensor from a user who is walking.
 *
 * Emits `{"heading": Double 0..360 from true north, "accuracy": Int}` where
 * accuracy is one of `SensorManager.SENSOR_STATUS_ACCURACY_*`, or -1 while the
 * platform has not reported one yet (treated as "don't nag" in Dart).
 *
 * Sensor callbacks land on the main looper — `registerListener` without an
 * explicit Handler uses the main thread — so touching the sink here is safe.
 */
class SukoonCompass(private val ctx: Context) :
    EventChannel.StreamHandler, SensorEventListener {

    /**
     * 20 ms / 50 Hz. `SENSOR_DELAY_UI` (60 ms) is visibly steppy on a dial this
     * size, and `SENSOR_DELAY_FASTEST` buys nothing a display can show while
     * costing real battery.
     */
    private val samplingUs = SensorManager.SENSOR_DELAY_GAME

    /** Below this the dial cannot move a visible pixel — skip the channel hop. */
    private val minDeltaDeg = 0.05

    private val sensors: SensorManager? =
        ctx.getSystemService(Context.SENSOR_SERVICE) as? SensorManager

    private var sink: EventChannel.EventSink? = null

    private val rotationMatrix = FloatArray(9)
    private val remapped = FloatArray(9)
    private val orientation = FloatArray(3)

    /** Fallback path only — held until both halves have arrived at least once. */
    private var gravity: FloatArray? = null
    private var geomagnetic: FloatArray? = null

    private var declination = 0.0f
    private var accuracy = -1
    private var lastSent: Double? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
        lastSent = null
        accuracy = -1
        gravity = null
        geomagnetic = null

        // Declination is resolved once, from the coordinates Dart is already
        // using for prayer times. It shifts by well under a tenth of a degree
        // across a city, so recomputing it per event would be pure waste.
        val args = arguments as? Map<*, *>
        val lat = (args?.get("lat") as? Number)?.toFloat()
        val lng = (args?.get("lng") as? Number)?.toFloat()
        declination = if (lat != null && lng != null) {
            try {
                GeomagneticField(lat, lng, 0f, System.currentTimeMillis()).declination
            } catch (_: Exception) {
                0f
            }
        } else {
            0f
        }

        val sm = sensors
        if (sm == null) {
            events?.error("no_sensor", "SensorManager unavailable", null)
            return
        }

        // Preference order: full fusion, then gyro-less fusion (cheaper and
        // present on most budget phones), then raw accel + mag as a last resort.
        val fused = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
            ?: sm.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)

        if (fused != null) {
            sm.registerListener(this, fused, samplingUs)
            return
        }

        val acc = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val mag = sm.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (acc == null || mag == null) {
            events?.error("no_sensor", "No rotation vector or magnetometer", null)
            return
        }
        sm.registerListener(this, acc, samplingUs)
        sm.registerListener(this, mag, samplingUs)
    }

    override fun onCancel(arguments: Any?) {
        sensors?.unregisterListener(this)
        sink = null
    }

    /**
     * Activity-destroy path. [onCancel] covers the normal case — Dart closing
     * the stream when the tab goes offscreen — but an Activity destroyed while
     * the qibla tab is still open never reaches it, and SensorManager holds a
     * registered listener (and through it this Activity) indefinitely.
     * Unregistering twice is harmless.
     */
    fun dispose() = onCancel(null)

    override fun onAccuracyChanged(sensor: Sensor?, value: Int) {
        // The fused sensor inherits the magnetometer's accuracy, so this is the
        // signal that drives the calibrate hint either way.
        if (sensor?.type == Sensor.TYPE_ROTATION_VECTOR ||
            sensor?.type == Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR ||
            sensor?.type == Sensor.TYPE_MAGNETIC_FIELD
        ) {
            if (value != accuracy) {
                accuracy = value
                // Push immediately: a phone sitting still next to a magnet must
                // still be able to raise the hint without any heading movement.
                lastSent?.let { emit(it, force = true) }
            }
        }
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null || sink == null) return
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR,
            Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR -> {
                // Some OEMs hand back 5 elements here and
                // getRotationMatrixFromVector throws on anything over 4.
                val v =
                    if (event.values.size > 4) event.values.copyOf(4) else event.values
                try {
                    SensorManager.getRotationMatrixFromVector(rotationMatrix, v)
                } catch (_: Exception) {
                    return
                }
                publish()
            }
            Sensor.TYPE_ACCELEROMETER -> {
                gravity = event.values.copyOf()
                publishFromRaw()
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                geomagnetic = event.values.copyOf()
                publishFromRaw()
            }
        }
    }

    private fun publishFromRaw() {
        val g = gravity ?: return
        val m = geomagnetic ?: return
        if (!SensorManager.getRotationMatrix(rotationMatrix, null, g, m)) return
        publish()
    }

    private fun publish() {
        // Remap for how the screen is currently oriented, or the dial reads 90°
        // out in landscape. Display.getRotation() is a cached local read.
        val (axisX, axisY) = when (displayRotation()) {
            Surface.ROTATION_90 ->
                SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
            Surface.ROTATION_180 ->
                SensorManager.AXIS_MINUS_X to SensorManager.AXIS_MINUS_Y
            Surface.ROTATION_270 ->
                SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
            else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
        }
        if (!SensorManager.remapCoordinateSystem(
                rotationMatrix, axisX, axisY, remapped
            )
        ) {
            return
        }
        SensorManager.getOrientation(remapped, orientation)

        // azimuth (rad, from magnetic north) → degrees from TRUE north
        var deg = Math.toDegrees(orientation[0].toDouble()) + declination
        deg = ((deg % 360.0) + 360.0) % 360.0
        emit(deg, force = false)
    }

    private fun emit(heading: Double, force: Boolean) {
        val previous = lastSent
        if (!force && previous != null) {
            var d = abs(heading - previous)
            if (d > 180.0) d = 360.0 - d
            if (d < minDeltaDeg) return
        }
        lastSent = heading
        sink?.success(mapOf("heading" to heading, "accuracy" to accuracy))
    }

    @Suppress("DEPRECATION")
    private fun displayRotation(): Int = try {
        if (Build.VERSION.SDK_INT >= 30) {
            ctx.display?.rotation ?: Surface.ROTATION_0
        } else {
            (ctx.getSystemService(Context.WINDOW_SERVICE) as WindowManager)
                .defaultDisplay.rotation
        }
    } catch (_: Exception) {
        Surface.ROTATION_0
    }
}
