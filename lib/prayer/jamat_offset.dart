/// Folding a "+15m"/"+30m" tap into the user's stored jamat delay.
///
/// Pure so it can be tested without a phone: the native side only knows
/// *how many minutes the user asked to push jamat by*, never what the current
/// effective delay is. `Prefs.jamatOffset` derives that — it snaps Zuhr/Isha to
/// the next half hour and defaults Fajr to 50 minutes with nothing stored — so
/// the addition has to happen on the Dart side, against the effective value.
library;

/// Widest offset the settings slider allows (Settings → jamat delay).
///
/// Learning must never push a stored offset past what the user can see and
/// undo on that slider.
const int maxJamatOffsetMinutes = 90;

/// [effective] plus [delayMinutes], clamped to the slider's range.
///
/// [effective] is what `Prefs.jamatOffset` currently resolves to (stored value
/// or default), NOT the raw stored int — adding to the raw value would read 0
/// for a prayer that has never been set and wipe its real default.
int learnJamatOffset({
  required int effective,
  required int delayMinutes,
  int max = maxJamatOffsetMinutes,
}) {
  if (delayMinutes <= 0) return effective.clamp(0, max);
  return (effective + delayMinutes).clamp(0, max);
}
