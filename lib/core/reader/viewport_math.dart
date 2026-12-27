// Viewport maths for the reader: panning ranges, overscroll and the pull
// that turns a page, momentum, zoom around a focal point, tap zones and
// swipe decisions. Pure Dart; the ReaderViewport widget only applies it.
//
// port: ui/base_reader.py
//   KineticConstants, OverscrollConstants
//   _apply_scroll_delta   -> dragAxis, overscrollOf, visualStretch
//   _finalize_scroll_gesture (pull to turn, pan lock) -> pullTurn
//   _kinetic_tick (decay, overscroll friction)        -> KineticFling
// New in v2 (touch, spec §8): focal zoom, rubber-band scale, tap zones,
// swipe-with-peek decisions. All distances are logical pixels.

import 'dart:math' as math;

// ---- Python constants ---------------------------------------------------

/// Overscroll (OverscrollConstants).
const double kMaxLogicalStretch = 250;
const double kPullDamping = 0.35;
const double kVisualDamping = 0.35;
const double kOverscrollFriction = 0.80;
const Duration kSnapBack = Duration(milliseconds: 250);
const double kPullThreshold = 150;
const double kEdgeTolerance = 10;

/// Momentum (KineticConstants).
const double kKineticDecay = 0.96;
const Duration kKineticTick = Duration(milliseconds: 16);
const double kMinVelocityPps = 50;

/// Movement below which a press is a tap, not a drag (CLICK_DEADZONE).
const double kTapDeadzone = 5;

// ---- Touch constants (v2) -------------------------------------------------

/// Touch slide turn: past its edge the page gives like any pull (damped
/// and capped). Released while flicked that way at [kSlideFlickVelocity]
/// (logical px/s) it slides away to reveal the next; slower, however far
/// it was pulled, it springs back.
const double kSlideFlickVelocity = 700;

/// A flick turns only when mostly sideways: within this many degrees of
/// horizontal, above or below (a diagonal flick springs back).
const double kSlideFlickMaxAngle = 30;
const Duration kSlideTurnDuration = Duration(milliseconds: 160);

/// Side tap zones' share of the width each (thirds by default).
const double kDefaultTapSideFraction = 1 / 3;

/// Pinch past the zoom limits resists with this exponent (0 = hard stop,
/// 1 = no resistance).
const double kRubberBandExponent = 0.35;

/// A pinch out stops at this share of the lowest zoom (fit page), however
/// far the fingers go.
const double kMinPinchShrink = 0.8;

/// Highest zoom, as a multiple of the fit-page scale (the top zoom level).
const double kMaxZoomOverFit = 8.0;

// ---- Axes ---------------------------------------------------------------

/// The scroll range of one axis: positions from [min] to [max]. A page
/// smaller than the viewport has no range (min == max).
class AxisRange {
  final double min;
  final double max;
  const AxisRange(this.min, this.max);

  /// Range for content of [content] px in a viewport of [viewport] px:
  /// 0 = the content's start at the viewport's start.
  factory AxisRange.of(double content, double viewport) => AxisRange(0, math.max(0, content - viewport));

  bool get hasRange => max > min;
  double clamp(double v) => v < min ? min : (v > max ? max : v);

  @override
  String toString() => 'AxisRange($min, $max)';
}

/// Where content smaller than the viewport sits: centred.
double centringInset(double content, double viewport) => math.max(0, (viewport - content) / 2);

/// Python `_apply_scroll_delta`, one axis. [value] is the logical scroll
/// position, which may lie past the range by up to [maxLogical] while
/// overscrolled. [delta] is the finger's movement (positive moves the
/// content towards +, so the scroll position decreases). Moving further
/// past an edge is damped; moving back is not.
double dragAxis(
  double value,
  double delta,
  AxisRange range, {
  required bool allowOverscroll,
  double maxLogical = kMaxLogicalStretch,
}) {
  var d = delta;
  if (allowOverscroll) {
    if (value < range.min && delta > 0) d = delta * kPullDamping;
    if (value > range.max && delta < 0) d = delta * kPullDamping;
  }
  final v = value - d;
  if (!allowOverscroll) return range.clamp(v);
  return v.clamp(range.min - maxLogical, range.max + maxLogical).toDouble();
}

/// How far [value] lies past the range (negative before the start).
double overscrollOf(double value, AxisRange range) => value - range.clamp(value);

/// The on-screen shift for an overscroll (Python _apply_overscroll).
double visualStretch(double overscroll) => -overscroll * kVisualDamping;

enum PageTurn { none, previous, next }

/// Python `_finalize_scroll_gesture`: on release, a horizontal pull past
/// [threshold] turns the page, unless the gesture began away from that
/// edge of a pannable page (pan lock: a pan that runs into the edge must
/// not turn the page). Reading direction is applied by the caller.
PageTurn pullTurn({
  required double overscroll,
  required AxisRange range,
  double? startValue,
  double threshold = kPullThreshold,
  double edgeTolerance = kEdgeTolerance,
}) {
  if (overscroll <= -threshold) {
    if (range.hasRange && startValue != null && startValue > range.min + edgeTolerance) return PageTurn.none;
    return PageTurn.previous;
  }
  if (overscroll >= threshold) {
    if (range.hasRange && startValue != null && startValue < range.max - edgeTolerance) return PageTurn.none;
    return PageTurn.next;
  }
  return PageTurn.none;
}

/// Whether a slide released [offset] past the edge (scroll sign) at
/// [velocity] (scroll sign, logical px/s) turns: only a flick further off,
/// and only a mostly sideways one ([across], the vertical speed, within
/// [kSlideFlickMaxAngle] of horizontal).
bool slideCompletes(
        {required double offset, required double velocity, double across = 0, double flick = kSlideFlickVelocity}) =>
    offset != 0 &&
    velocity * offset.sign >= flick &&
    across.abs() <= velocity.abs() * math.tan(kSlideFlickMaxAngle * math.pi / 180);

// ---- Momentum -------------------------------------------------------------

/// Python `_kinetic_tick` for one axis: velocity decays by [kKineticDecay]
/// per 16 ms tick, or by [kOverscrollFriction] while overscrolled, and
/// stops below [kMinVelocityPps].
class KineticFling {
  /// Scroll-position velocity in px/s (sign as the scroll value).
  double velocity;
  KineticFling(this.velocity);

  bool get done => velocity.abs() < kMinVelocityPps;

  /// Advances [elapsed]; returns the scroll-position change.
  double step(Duration elapsed, {required bool overscrolled}) {
    if (done) return 0;
    final ticks = elapsed.inMicroseconds / kKineticTick.inMicroseconds;
    final move = velocity * elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    velocity *= math.pow(overscrolled ? kOverscrollFriction : kKineticDecay, ticks);
    if (done) velocity = 0;
    return move;
  }
}

// ---- Zoom -----------------------------------------------------------------

/// Scroll position after zooming from [oldScale] to [newScale] so that the
/// content point under [focal] (viewport coordinates) stays under it.
/// [insetOld]/[insetNew] are the centring insets before and after.
double zoomScroll({
  required double scroll,
  required double oldScale,
  required double newScale,
  required double focal,
  double insetOld = 0,
  double insetNew = 0,
}) {
  final contentPoint = (scroll + focal - insetOld) / oldScale;
  return contentPoint * newScale - focal + insetNew;
}

/// A pinch scale held to [min]..[max] with resistance past either end, so
/// the page stretches a little and springs back on release; below [min]
/// it stops at kMinPinchShrink of it.
double rubberBandScale(double raw, double min, double max) {
  if (raw < min) return math.max(min * math.pow(raw / min, kRubberBandExponent), min * kMinPinchShrink);
  if (raw > max) return max * math.pow(raw / max, kRubberBandExponent);
  return raw;
}

// ---- Taps and swipes ------------------------------------------------------

enum TapZone { previous, menu, next }

/// Which zone a tap at [x] falls in. The side zones are [sideFraction] of
/// [width] each; right-to-left reading swaps them.
TapZone tapZoneAt(double x, double width, {bool rtl = false, double sideFraction = kDefaultTapSideFraction}) {
  final side = width * sideFraction;
  final TapZone left = rtl ? TapZone.next : TapZone.previous;
  final TapZone right = rtl ? TapZone.previous : TapZone.next;
  if (x < side) return left;
  if (x > width - side) return right;
  return TapZone.menu;
}
