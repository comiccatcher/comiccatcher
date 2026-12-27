// A setting stepped in tenths between limits, shown as a percentage: the
// UI scale and the card size.

/// Values kept to tenths, so repeated steps do not drift.
double _tenths(double v) => (v * 10).round() / 10;

class ScaleRange {
  final double min;
  final double max;
  final double step;
  final double initial;

  const ScaleRange({required this.min, required this.max, required this.step, required this.initial});

  /// A saved value made safe: in range, and [initial] when missing.
  double clamp(double? v) => v == null || v.isNaN ? initial : _tenths(v.clamp(min, max));

  /// One step larger ([direction] 1) or smaller (-1).
  double stepped(double current, int direction) => clamp(current + direction * step);
}

/// "120 %" for display.
String scalePercentLabel(double v) => '${(v * 100).round()} %';
