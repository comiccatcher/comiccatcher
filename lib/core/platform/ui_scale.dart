// The user's UI scale: Ctrl + / - / 0 (and Settings) change it.
//
// port: ui/app_layout.py (_change_scale, _reset_scale),
//       ui/theme_manager.py (UIConstants.set_scale: clamped 0.5 - 3.0).
// Python's reset re-reads the screen's DPI; Flutter applies the device
// pixel ratio itself, so the reset scale is simply 1.

/// Python set_scale's limits and _change_scale's step.
const double kUiScaleMin = 0.5;
const double kUiScaleMax = 3.0;
const double kUiScaleStep = 0.1;
const double kUiScaleDefault = 1.0;

/// Scales are kept to tenths, so repeated steps do not drift.
double _tenths(double v) => (v * 10).round() / 10;

/// A saved scale made safe: in range, and the default when missing.
double clampUiScale(double? v) =>
    v == null || v.isNaN ? kUiScaleDefault : _tenths(v.clamp(kUiScaleMin, kUiScaleMax));

/// One step larger ([direction] 1) or smaller (-1).
double stepUiScale(double current, int direction) => clampUiScale(current + direction * kUiScaleStep);

/// "120 %" for display.
String uiScaleLabel(double v) => '${(v * 100).round()} %';
