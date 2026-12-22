// Fit modes, zoom clamping and zoom-level cycling.
//
// port: ui/base_reader.py (FitMode, _FIT_CYCLE, _get_min_scale, _zoom,
//       _cycle_zoom, _cycle_fit, _apply_fit scale choice)

import 'dart:math' as math;

enum FitMode {
  fitPage,
  fitWidth,
  fitHeight,
  original,
  custom;

  /// Fit button/key cycle; from custom it restarts at [fitPage].
  static const List<FitMode> cycle = [fitPage, fitWidth, fitHeight, original];

  FitMode get nextInCycle {
    final i = cycle.indexOf(this);
    return i < 0 ? cycle.first : cycle[(i + 1) % cycle.length];
  }
}

/// Keyboard zoom steps (+ / -).
const double kZoomStepIn = 1.05;
const double kZoomStepOut = 0.95;

/// Zoom-cycle levels, as multiples of the fit-page scale (double-click/tap).
const List<double> kZoomLevels = [1.0, 1.5, 2.5, 4.0];

/// Scale used when the content size is unknown.
const double kMinScaleFallback = 0.1;

/// Assumed page aspect (height / width) for continuous layout.
const double kDefaultPageAspect = 1.5;

/// Page heights visible at minimum zoom in continuous layout.
const double kContinuousViewPages = 1.5;

/// Scale changes smaller than this are ignored.
const double kScaleEpsilon = 0.0001;

/// Scale that shows the whole content in the viewport.
double fitPageScale(double contentW, double contentH, double vpW, double vpH) {
  if (contentW <= 0 || contentH <= 0) return kMinScaleFallback;
  return math.min(vpW / contentW, vpH / contentH);
}

/// Continuous layout's fit-page (minimum) scale: about
/// [kContinuousViewPages] page heights, never wider than the viewport.
double continuousFitPageScale(double stripW, double vpW, double vpH) {
  if (stripW <= 0) return kMinScaleFallback;
  final targetH = stripW * kDefaultPageAspect * kContinuousViewPages;
  return math.min(vpH / targetH, vpW / stripW);
}

/// Scale for a fit mode; null for [FitMode.custom] (keep the current scale).
double? fitScale(FitMode mode, double contentW, double contentH, double vpW, double vpH) => switch (mode) {
      FitMode.fitPage => fitPageScale(contentW, contentH, vpW, vpH),
      FitMode.fitWidth => contentW > 0 ? vpW / contentW : null,
      FitMode.fitHeight => contentH > 0 ? vpH / contentH : null,
      FitMode.original => 1.0,
      FitMode.custom => null,
    };

/// Continuous layout: fit width and original apply; fit height has no
/// meaning for a strip and acts as fit page (as agreed for v2; Python's
/// strip has no case for it). Null for custom (keep the zoom).
double? continuousFitScale(FitMode mode, double stripW, double vpW, double vpH) => switch (mode) {
      FitMode.fitPage || FitMode.fitHeight => continuousFitPageScale(stripW, vpW, vpH),
      FitMode.fitWidth => stripW > 0 ? vpW / stripW : null,
      FitMode.original => 1.0,
      FitMode.custom => null,
    };

/// Result of a zoom request.
typedef ZoomResult = ({double scale, FitMode fit});

/// Applies a zoom [factor] to [current], never below [minScale] (fit page).
///
/// - Zooming out past the floor stops at it; zooming out again at the floor
///   snaps to [FitMode.fitPage].
/// - Zooming in leaves fit modes for [FitMode.custom].
/// - Python quirk kept: zooming out within a fit mode does not switch it to
///   custom (the mode re-applies on the next layout change).
ZoomResult zoomBy({required double current, required double factor, required double minScale, required FitMode fit}) {
  var f = factor;
  if (current * f < minScale) {
    if (current <= minScale) return (scale: minScale, fit: FitMode.fitPage);
    f = minScale / current;
  }
  final newFit = (fit != FitMode.custom && f > 1.0) ? FitMode.custom : fit;
  final scale = (f - 1.0).abs() > kScaleEpsilon ? current * f : current;
  return (scale: scale, fit: newFit);
}

/// Next step of the zoom cycle after [levelIndex]: index 0 returns to fit
/// page, the others zoom to a multiple of the fit-page scale.
({int levelIndex, double scale, FitMode fit}) cycleZoom(int levelIndex, double fitPage) {
  final next = (levelIndex + 1) % kZoomLevels.length;
  if (next == 0) return (levelIndex: 0, scale: fitPage, fit: FitMode.fitPage);
  return (levelIndex: next, scale: fitPage * kZoomLevels[next], fit: FitMode.custom);
}
