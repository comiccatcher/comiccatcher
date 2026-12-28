// The user's UI scale: Ctrl + / - / 0 (and Settings) change it.
//
// port: ui/app_layout.py (_change_scale, _reset_scale),
//       ui/theme_manager.py (UIConstants.set_scale: clamped 0.5 - 3.0).
// Python's reset re-reads the screen's DPI; Flutter applies the device
// pixel ratio itself, so the reset scale is simply 1.

import 'scale_range.dart';

/// Python set_scale's limits and _change_scale's step.
const ScaleRange kUiScaleRange = ScaleRange(min: 0.5, max: 3.0, step: 0.1, initial: 1.0);
const double kUiScaleMin = 0.5;
const double kUiScaleMax = 3.0;
const double kUiScaleStep = 0.1;
const double kUiScaleDefault = 1.0;

/// TV mode: the window height drawn at the user's scale as set, Android
/// TV's own layout height (a 1080p TV is 960 x 540 there, drawn at twice
/// the density). A taller window (a 1080p one on Linux, at single density)
/// scales up to match.
const double kTvReferenceHeight = 540;

/// The scale the app draws at: in TV mode the user's [setting] times the
/// window's height over [kTvReferenceHeight], within the scale's limits;
/// otherwise the setting.
double effectiveUiScale(double setting, {required bool tv, required double windowHeight}) {
  if (!tv || windowHeight <= 0) return setting;
  return (setting * windowHeight / kTvReferenceHeight).clamp(kUiScaleMin, kUiScaleMax);
}

/// A saved scale made safe: in range, and the default when missing.
double clampUiScale(double? v) => kUiScaleRange.clamp(v);

/// One step larger ([direction] 1) or smaller (-1).
double stepUiScale(double current, int direction) => kUiScaleRange.stepped(current, direction);

/// "120 %" for display.
String uiScaleLabel(double v) => scalePercentLabel(v);
