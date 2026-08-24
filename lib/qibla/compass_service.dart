import 'dart:async';

import 'package:flutter/services.dart';

import 'package:sukoon/constants.dart';

/// One heading sample from the platform.
class CompassReading {
  const CompassReading({required this.heading, required this.accuracy});

  /// Degrees clockwise from **true** north, [0, 360). Declination is applied
  /// natively, because [qiblaBearing] is a great-circle bearing from true north
  /// and comparing it against a magnetic heading is wrong by ~2° in Pakistan —
  /// most of the ±3° alignment window.
  final double heading;

  /// Raw `SensorManager.SENSOR_STATUS_ACCURACY_*`, or -1 when the platform has
  /// not reported one yet.
  final int accuracy;

  /// The platform saying the magnetometer needs a figure-8. Authoritative, in a
  /// way the old heading-scatter heuristic was not: scatter cannot tell an
  /// uncalibrated sensor from a user who is walking.
  bool get needsCalibration =>
      accuracy >= 0 && accuracy <= SensorAccuracy.low;
}

/// Sensor accuracy constants, mirroring `android.hardware.SensorManager`.
class SensorAccuracy {
  SensorAccuracy._();

  static const unreliable = 0;
  static const low = 1;
  static const medium = 2;
  static const high = 3;
}

/// Live compass headings from Android's fused rotation-vector sensor.
///
/// All the orientation maths lives in Kotlin ([SukoonCompass]) because the
/// platform's fused sensor is drift-free, tilt-compensated, delivered at 50 Hz,
/// and cannot be reached from Dart at all — `sensors_plus` exposes only raw
/// accelerometer/magnetometer/gyroscope at 5 Hz by default. This class is
/// deliberately nothing but a typed channel wrapper.
///
/// Adds error `'no_sensor'` when the phone has no usable sensor, which the
/// qibla screen renders as the static-bearing fallback.
class CompassService {
  static const _channel = EventChannel(Channels.compass);

  /// [lat]/[lng] are needed for the declination lookup, so pass the same
  /// coordinates the prayer times use.
  Stream<CompassReading> readings({
    required double lat,
    required double lng,
  }) {
    return _channel
        .receiveBroadcastStream(<String, Object?>{'lat': lat, 'lng': lng})
        .map((event) {
      final map = event as Map<Object?, Object?>;
      return CompassReading(
        heading: (map['heading'] as num).toDouble(),
        accuracy: (map['accuracy'] as num?)?.toInt() ?? -1,
      );
    });
  }
}
