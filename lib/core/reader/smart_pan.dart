// Smart (typewriter) stepping, the edge bumper, and where a turned page
// starts.
//
// port: ui/base_reader.py (_smart_scroll, keyPressEvent arrow/page keys,
//       _show_page scroll reset)
//
// Positions are logical pixels as doubles; Python truncates step sizes to
// whole pixels because Qt scroll bars are integer-based.

import 'fit_zoom.dart';
import 'spreads.dart';

/// Forward step across the reading direction, as a fraction of viewport width.
const double kSmartPanStepH = 0.15;

/// Forward step down the page, as a fraction of viewport height (the rest overlaps).
const double kSmartPanStepV = 0.4;

/// Remaining horizontal travel below which the row counts as done.
const double kSmartPanSkipThresholdH = 0.1;

/// Remaining vertical travel below which the page counts as done.
const double kSmartPanSkipThresholdV = 0.05;

/// A scroll axis: current offset within [min]..[max].
class ScrollAxis {
  final double value;
  final double min;
  final double max;
  const ScrollAxis(this.value, this.min, this.max);

  bool get hasRange => max > min;
  double clamp(double v) => v < min ? min : (v > max ? max : v);
}

/// What a step does.
sealed class StepResult {
  const StepResult();
}

/// Scroll to ([x], [y]).
class PanTo extends StepResult {
  final double x;
  final double y;
  const PanTo(this.x, this.y);

  @override
  bool operator ==(Object other) => other is PanTo && other.x == x && other.y == y;
  @override
  int get hashCode => Object.hash(x, y);
  @override
  String toString() => 'PanTo($x, $y)';
}

/// Turn the page; when going back, land on the previous page's end corner.
class TurnPage extends StepResult {
  final bool forward;
  const TurnPage({required this.forward});

  @override
  bool operator ==(Object other) => other is TurnPage && other.forward == forward;
  @override
  int get hashCode => forward.hashCode;
  @override
  String toString() => 'TurnPage(forward: $forward)';
}

/// Leave the input to normal scrolling.
class PassThrough extends StepResult {
  const PassThrough();
  @override
  bool operator ==(Object other) => other is PassThrough;
  @override
  int get hashCode => 0;
}

/// One smart step (wheel notch, Space/Shift+Space, tap zone).
///
/// - Fit page: turn the page.
/// - Continuous: scroll normally; turn only at the top/bottom.
/// - Otherwise (zoomed, fit width/height, original), typewriter order:
///   forward pans across in the reading direction, then drops down a row
///   and returns to the row start, then turns the page. Back reverses this,
///   returning to the row end. Leftover travel under the skip thresholds
///   is skipped.
StepResult smartStep({
  required bool forward,
  required FitMode fit,
  required PageLayout layout,
  required ScrollAxis h,
  required ScrollAxis v,
  required double viewportWidth,
  required double viewportHeight,
  bool rtl = false,
}) {
  if (layout == PageLayout.continuous) {
    if (forward && v.value >= v.max) return const TurnPage(forward: true);
    if (!forward && v.value <= v.min) return const TurnPage(forward: false);
    return const PassThrough();
  }
  if (fit == FitMode.fitPage) return TurnPage(forward: forward);

  final stepH = viewportWidth * kSmartPanStepH;
  final stepV = viewportHeight * kSmartPanStepV;
  final skipH = viewportWidth * kSmartPanSkipThresholdH;
  final skipV = viewportHeight * kSmartPanSkipThresholdV;

  // Moving "along the row" means toward max for LTR forward / RTL back.
  final towardMax = forward != rtl;

  if (h.hasRange) {
    final remaining = towardMax ? h.max - h.value : h.value - h.min;
    if (remaining > skipH) {
      return PanTo(h.clamp(h.value + (towardMax ? stepH : -stepH)), v.value);
    }
  }

  if (v.hasRange) {
    final remaining = forward ? v.max - v.value : v.value - v.min;
    if (remaining > skipV) {
      final y = v.clamp(v.value + (forward ? stepV : -stepV));
      // Next row starts at the row start (forward) or end (back).
      final x = towardMax ? h.min : h.max;
      return PanTo(x, y);
    }
  }

  return TurnPage(forward: forward);
}

/// Scroll position for a newly shown page: the start corner, or the end
/// corner when arriving by going back. RTL rows start at the right.
({double x, double y}) landingPosition({
  required bool arrivedBack,
  required ScrollAxis h,
  required ScrollAxis v,
  bool rtl = false,
}) {
  if (arrivedBack) return (x: rtl ? h.min : h.max, y: v.max);
  return (x: rtl ? h.max : h.min, y: v.min);
}

/// What a directional key press does at a page edge.
enum BumperAction {
  /// Scroll within the page.
  scroll,

  /// At the edge: the next press of the same key turns the page.
  armed,

  /// Turn the page.
  turn,
}

/// Edge bumper: when a page can scroll in a direction, a key press at its
/// edge must be repeated before the page turns, so panning never turns the
/// page by surprise. Pages with no range in that direction turn at once.
class EdgeBumper {
  Object? _armedKey;

  Object? get armedKey => _armedKey;

  /// Handles a press of [key]. [canScroll]: not yet at the edge in the key's
  /// direction. [hasRange]: the axis scrolls at all.
  BumperAction press(Object key, {required bool canScroll, required bool hasRange}) {
    if (hasRange && canScroll) {
      _armedKey = null;
      return BumperAction.scroll;
    }
    if (!hasRange || _armedKey == key) {
      _armedKey = null;
      return BumperAction.turn;
    }
    _armedKey = key;
    return BumperAction.armed;
  }

  /// Any other input, or a page change, disarms the bumper.
  void reset() => _armedKey = null;
}
