// Continuous vertical mode: the book as one strip of pages, top to bottom,
// with no gaps, each page scaled to the strip's width (the first page's).
// Positions are in strip widths (a page of aspect 1.5 is 1.5 tall).
//
// port: ui/base_reader.py (_load_continuous_layout, _sync_continuous_scene_rect,
//       _check_continuous_virtualization)

import 'dart:math' as math;

// The strip's fit scales are in fit_zoom.dart (continuousFitScale).

/// A continuous step (touch side tap, Space) scrolls this share of the
/// screen, keeping a little of what was read in view.
const double kContinuousStepFraction = 0.9;

/// A mouse wheel notch scrolls this share of the screen (as Qt's
/// QGraphicsView: three lines of a twentieth each).
const double kContinuousWheelFraction = 0.15;

/// Pages within this many screen heights beyond the screen are laid out
/// and loaded ahead.
const double kContinuousLookahead = 1.0;

/// Pages laid out down the strip.
class StripLayout {
  /// Top of each page, then the strip's end (length + 1 entries).
  final List<double> _tops;

  /// [aspects]: each page's height / width.
  StripLayout(List<double> aspects) : _tops = List.filled(aspects.length + 1, 0) {
    for (var i = 0; i < aspects.length; i++) {
      _tops[i + 1] = _tops[i] + aspects[i];
    }
  }

  int get length => _tops.length - 1;
  double get height => _tops.last;
  double top(int i) => _tops[i];
  double heightOf(int i) => _tops[i + 1] - _tops[i];

  /// The page at [u] (clamped to the strip).
  int pageAt(double u) {
    if (length == 0) return 0;
    var lo = 0, hi = length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (_tops[mid] <= u) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  /// The pages overlapping [from] to [to].
  List<int> pagesBetween(double from, double to) {
    if (length == 0 || to <= 0 || from >= height) return const [];
    final first = pageAt(math.max(0, from)), last = pageAt(math.min(to, height));
    return [for (var i = first; i <= last; i++) i];
  }

  /// Where [u] on the [old] layout is on this one: the same page, the same
  /// share of the way into it. A page above that turns out taller or shorter
  /// than its placeholder then does not move what is on screen.
  double carry(StripLayout old, double u) {
    if (old.length == 0 || length == 0) return u;
    final p = old.pageAt(u);
    if (p >= length) return u;
    final h = old.heightOf(p);
    final share = h > 0 ? ((u - old.top(p)) / h).clamp(0.0, 1.0) : 0.0;
    return top(p) + share * heightOf(p);
  }
}
