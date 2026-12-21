// The reader's page viewport: one page at a time, with touch gestures.
//
// Spec §8 "Touch reinterpretation". Not InteractiveViewer: its gesture model
// cannot express typewriter steps or pull-to-turn. All decisions come from
// core/reader (viewport_math, smart_pan, fit_zoom); this widget only routes
// gestures and animates.
//
// Page turning is the Python reader's, on every device: pages change
// instantly (no sliding strip, no neighbour peeking in).
//   drag: pans what is larger than the screen; past a horizontal edge (or
//     at once, when the page fits the width) the pull builds up damped and
//     a round arrow slides in from that side (NavIndicator), turning to the
//     accent colour once a release would turn the page (pullTurn). Where the
//     page is wider than the screen it also stretches. A touch pan that
//     began away from the edge does not turn (pan lock); a mouse drag has
//     no pan lock, as in Python's mouse path.
//   pinch: zoom around the fingers, rubber-banding past the limits
//   double tap: zoom in on that point; when zoomed, back to fit
//   tap: side thirds = back / forward (typewriter steps when zoomed),
//     middle = toggle the chrome
//
// port: ui/base_reader.py (_apply_scroll_delta, _apply_overscroll,
//       _finalize_scroll_gesture, mouse release), components/nav_indicator.py

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/reader/fit_zoom.dart';
import '../../core/reader/smart_pan.dart';
import '../../core/reader/spreads.dart';
import '../../core/reader/viewport_math.dart';
import '../../data/reader/page_source.dart';
import '../style/ui_constants.dart';

/// Double tap zooms to this multiple of fit page (a level of kZoomLevels).
final double kDoubleTapZoom = kZoomLevels[2];

/// Within this factor of fit, a zoom settles back to fit.
const double kSnapToFitFactor = 1.02;

const Duration kZoomAnimation = Duration(milliseconds: 220);
const Duration kPanStepAnimation = Duration(milliseconds: 180);

/// Re-decoded page widths are rounded up to this, so small zoom changes do
/// not re-decode.
const int kDecodeWidthStep = 256;

class ReaderViewport extends StatefulWidget {
  final PageSource source;

  /// The page shown. The viewport reports turns through [onIndexChanged];
  /// the parent may also set it (scrubber jumps).
  final int index;
  final ValueChanged<int> onIndexChanged;
  final VoidCallback onToggleChrome;

  /// Called when a turn is attempted past the first (false) or last (true)
  /// page (the adjacent-book card hangs off this later).
  final ValueChanged<bool>? onBoundary;
  final bool rtl;
  final Color background;

  const ReaderViewport({
    super.key,
    required this.source,
    required this.index,
    required this.onIndexChanged,
    required this.onToggleChrome,
    this.onBoundary,
    this.rtl = false,
    this.background = Colors.black,
  });

  @override
  State<ReaderViewport> createState() => ReaderViewportState();
}

class ReaderViewportState extends State<ReaderViewport> with TickerProviderStateMixin {
  late int _index = widget.index;
  Size _vp = Size.zero;

  FitMode _fit = FitMode.fitPage;
  double _scale = 1;

  /// Zoom as a multiple of fit page, kept across pages in custom zoom.
  double _zoomOverFit = 1;

  /// Logical scroll position; may lie past the range while overscrolled.
  double _x = 0, _y = 0;

  /// Scale pages are decoded for (changes only when a zoom settles).
  double _decodeScale = 1;

  // Gesture state.
  bool _pinching = false;
  double _startScale = 1;
  double? _startX;

  /// The drag is a mouse drag (no pan lock, as in Python's mouse path).
  bool _mouseDrag = false;
  Offset _lastFocal = Offset.zero;
  Offset? _doubleTapAt;

  late final AnimationController _anim = AnimationController(vsync: this);
  VoidCallback? _animTick;
  Ticker? _fling;

  bool get zoomed => _scale > _minScale * kSnapToFitFactor;
  int get index => _index;

  @override
  void initState() {
    super.initState();
    _loadAndRefit(_index);
  }

  @override
  void didUpdateWidget(ReaderViewport old) {
    super.didUpdateWidget(old);
    if (widget.index != _index) _show(widget.index, arrivedBack: widget.index < _index, report: false);
  }

  @override
  void dispose() {
    _anim.dispose();
    _fling?.dispose();
    super.dispose();
  }

  // ---- Geometry -----------------------------------------------------------

  /// Natural size of page [i]; a placeholder shape until it has loaded.
  Size _pageSize(int i) {
    final p = widget.source.peek(i);
    if (p != null && p.width > 0 && p.height > 0) return Size(p.width.toDouble(), p.height.toDouble());
    return Size(1000, 1000 * kDefaultPageAspect);
  }

  double _fitPageFor(int i) {
    final s = _pageSize(i);
    return fitPageScale(s.width, s.height, _vp.width, _vp.height);
  }

  double get _minScale => _fitPageFor(_index);
  double get _maxScale => _minScale * kMaxZoomOverFit;

  Size get _content => _pageSize(_index) * _scale;
  AxisRange get _rangeX => AxisRange.of(_content.width, _vp.width);
  AxisRange get _rangeY => AxisRange.of(_content.height, _vp.height);

  bool _hasPage(int i) => i >= 0 && i < widget.source.pageCount;

  /// The page a forward (or back) step leads to, in reading order.
  int _neighbour(bool forward) => forward ? _index + 1 : _index - 1;

  /// Scale for the current fit mode (custom keeps the zoom over fit).
  double _scaleFor(int i) {
    final s = _pageSize(i);
    if (_fit == FitMode.custom) return _fitPageFor(i) * _zoomOverFit;
    return fitScale(_fit, s.width, s.height, _vp.width, _vp.height) ?? _fitPageFor(i);
  }

  void _refit({bool arrivedBack = false}) {
    _scale = _scaleFor(_index);
    final h = ScrollAxis(_x, _rangeX.min, _rangeX.max);
    final v = ScrollAxis(_y, _rangeY.min, _rangeY.max);
    final land = landingPosition(arrivedBack: arrivedBack, h: h, v: v, rtl: widget.rtl);
    _x = land.x;
    _y = land.y;
  }

  void _loadAndRefit(int i) {
    widget.source.prefetchAround(i);
    if (widget.source.peek(i) != null) return;
    widget.source.page(i).then((_) {
      if (!mounted || i != _index) return;
      setState(_refit);
    }, onError: (_) {});
  }

  // ---- Page changes -----------------------------------------------------------

  void _show(int i, {required bool arrivedBack, bool report = true}) {
    _stopMotion();
    _index = i;
    _refit(arrivedBack: arrivedBack);
    _decodeScale = _scale;
    _loadAndRefit(i);
    setState(() {});
    if (report) widget.onIndexChanged(i);
  }

  /// Turns one page, at once (Python _next / _prev).
  void turn(bool forward) {
    final target = _neighbour(forward);
    if (!_hasPage(target)) {
      widget.onBoundary?.call(forward);
      _snapBack();
      return;
    }
    _show(target, arrivedBack: !forward);
  }

  // ---- Animation helpers ------------------------------------------------------

  void _stopMotion() {
    _anim.stop();
    if (_animTick != null) _anim.removeListener(_animTick!);
    _animTick = null;
    _fling?.stop();
  }

  void _animate(Duration d, void Function(double t) apply, {VoidCallback? then, Curve curve = Curves.easeOutQuad}) {
    _stopMotion();
    _anim.duration = d;
    final tick = _animTick = () => setState(() => apply(curve.transform(_anim.value)));
    _anim.addListener(tick);
    _anim.forward(from: 0).whenComplete(() {
      _anim.removeListener(tick);
      if (identical(_animTick, tick)) _animTick = null;
      then?.call();
    });
  }

  void _animatePanTo(double x, double y, {Duration d = kPanStepAnimation}) {
    final fx = _x, fy = _y;
    _animate(d, (t) {
      _x = fx + (x - fx) * t;
      _y = fy + (y - fy) * t;
    });
  }

  /// Animates to [target] scale keeping [focal] still, then settles the
  /// scroll into range.
  void _animateZoom(double target, Offset focal, {required FitMode fit}) {
    final s0 = _scale, x0 = _x, y0 = _y;
    final size = _pageSize(_index);
    final inset0 = Offset(centringInset(size.width * s0, _vp.width), centringInset(size.height * s0, _vp.height));
    _animate(kZoomAnimation, (t) {
      final s = s0 + (target - s0) * t;
      final inset = Offset(centringInset(size.width * s, _vp.width), centringInset(size.height * s, _vp.height));
      _scale = s;
      _x = _rangeX.clamp(zoomScroll(
          scroll: x0, oldScale: s0, newScale: s, focal: focal.dx, insetOld: inset0.dx, insetNew: inset.dx));
      _y = _rangeY.clamp(zoomScroll(
          scroll: y0, oldScale: s0, newScale: s, focal: focal.dy, insetOld: inset0.dy, insetNew: inset.dy));
    }, then: () {
      _fit = fit;
      _zoomOverFit = _scale / _minScale;
      setState(() => _decodeScale = _scale);
    });
  }

  void _snapBack() {
    final tx = _rangeX.clamp(_x), ty = _rangeY.clamp(_y);
    if (tx == _x && ty == _y) return;
    _animatePanTo(tx, ty, d: kSnapBack);
  }

  void _startFling(Velocity v) {
    // Scroll moves against the finger.
    final fx = KineticFling(-v.pixelsPerSecond.dx), fy = KineticFling(-v.pixelsPerSecond.dy);
    if (fx.done && fy.done) return _snapBack();
    _stopMotion();
    Duration last = Duration.zero;
    _fling?.dispose();
    _fling = createTicker((elapsed) {
      final dt = elapsed - last;
      last = elapsed;
      final rx = _rangeX, ry = _rangeY;
      setState(() {
        _x = rx.clamp(_x + fx.step(dt, overscrolled: false));
        _y = ry.clamp(_y + fy.step(dt, overscrolled: false));
        // Running into an edge ends that axis.
        if (_x == rx.min || _x == rx.max) fx.velocity = 0;
        if (_y == ry.min || _y == ry.max) fy.velocity = 0;
      });
      if (fx.done && fy.done) _fling?.stop();
    })
      ..start();
  }

  // ---- Gestures ---------------------------------------------------------------

  // Python scales its pull distances with the UI scale.
  double get _maxLogical => UIConstants.s(kMaxLogicalStretch);
  double get _threshold => UIConstants.s(kPullThreshold);

  void _onScaleStart(ScaleStartDetails d) {
    _stopMotion();
    _pinching = d.pointerCount >= 2;
    _mouseDrag = d.kind == PointerDeviceKind.mouse;
    _startScale = _scale;
    _startX = _x;
    _lastFocal = d.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final focal = d.localFocalPoint;
    final delta = focal - _lastFocal;
    _lastFocal = focal;
    if (d.pointerCount >= 2) _pinching = true;

    setState(() {
      if (_pinching) {
        final size = _pageSize(_index);
        final s0 = _scale;
        final s1 = rubberBandScale(_startScale * d.scale, _minScale, _maxScale);
        final i0 = Offset(centringInset(size.width * s0, _vp.width), centringInset(size.height * s0, _vp.height));
        final i1 = Offset(centringInset(size.width * s1, _vp.width), centringInset(size.height * s1, _vp.height));
        _scale = s1;
        _x = zoomScroll(scroll: _x, oldScale: s0, newScale: s1, focal: focal.dx, insetOld: i0.dx, insetNew: i1.dx) -
            delta.dx;
        _y = zoomScroll(scroll: _y, oldScale: s0, newScale: s1, focal: focal.dy, insetOld: i0.dy, insetNew: i1.dy) -
            delta.dy;
        return;
      }
      // Horizontally the pull builds up even when the page fits the width
      // (it drives the page turn); vertically only where there is a range.
      _x = dragAxis(_x, delta.dx, _rangeX, allowOverscroll: true, maxLogical: _maxLogical);
      _y = _rangeY.hasRange
          ? dragAxis(_y, delta.dy, _rangeY, allowOverscroll: true, maxLogical: _maxLogical)
          : _rangeY.min;
    });
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (_pinching) {
      _pinching = false;
      final target = _scale.clamp(_minScale, _maxScale).toDouble();
      final toFit = target <= _minScale * kSnapToFitFactor;
      _animateZoom(toFit ? _minScale : target, _lastFocal, fit: toFit ? FitMode.fitPage : FitMode.custom);
      return;
    }
    // A long enough pull past the edge turns.
    final turnTo = pullTurn(
      overscroll: overscrollOf(_x, _rangeX),
      range: _rangeX,
      startValue: _mouseDrag ? null : _startX,
      threshold: _threshold,
      edgeTolerance: UIConstants.s(kEdgeTolerance),
    );
    if (turnTo != PageTurn.none) {
      // Pulling past the right edge (positive) reads as "next" for LTR.
      final forward = (turnTo == PageTurn.next) != widget.rtl;
      if (_hasPage(_neighbour(forward))) {
        _show(_neighbour(forward), arrivedBack: !forward);
        return;
      }
      widget.onBoundary?.call(forward);
    }
    if (overscrollOf(_x, _rangeX) != 0 || overscrollOf(_y, _rangeY) != 0) {
      _snapBack();
    } else {
      _startFling(d.velocity);
    }
  }

  void _onTapUp(TapUpDetails d) {
    final zone = tapZoneAt(d.localPosition.dx, _vp.width, rtl: widget.rtl);
    if (zone == TapZone.menu) {
      widget.onToggleChrome();
      return;
    }
    step(zone == TapZone.next);
  }

  /// A forward/back step: typewriter pan when the page is larger than the
  /// screen, else a page turn (Python smart step).
  void step(bool forward) {
    final fitsScreen = !_rangeX.hasRange && !_rangeY.hasRange;
    final r = smartStep(
      forward: forward,
      fit: fitsScreen ? FitMode.fitPage : (_fit == FitMode.fitPage ? FitMode.custom : _fit),
      layout: PageLayout.single,
      h: ScrollAxis(_rangeX.clamp(_x), _rangeX.min, _rangeX.max),
      v: ScrollAxis(_rangeY.clamp(_y), _rangeY.min, _rangeY.max),
      viewportWidth: _vp.width,
      viewportHeight: _vp.height,
      rtl: widget.rtl,
    );
    switch (r) {
      case PanTo(:final x, :final y):
        _animatePanTo(x, y);
      case TurnPage(:final forward):
        turn(forward);
      case PassThrough():
        break;
    }
  }

  void _onDoubleTap() {
    final at = _doubleTapAt ?? _vp.center(Offset.zero);
    if (zoomed) {
      _animateZoom(_minScale, at, fit: FitMode.fitPage);
    } else {
      _animateZoom(_minScale * kDoubleTapZoom, at, fit: FitMode.custom);
    }
  }

  // ---- Build --------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final vp = box.biggest;
      if (vp != _vp) {
        final first = _vp == Size.zero;
        _vp = vp;
        // Rotation or resize: keep the page, refit (spec: keep the page).
        _refit(arrivedBack: false);
        if (first) _decodeScale = _scale;
      }
      return RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          ScaleGestureRecognizer: GestureRecognizerFactoryWithHandlers<ScaleGestureRecognizer>(
            () => ScaleGestureRecognizer(),
            (r) => r
              ..onStart = _onScaleStart
              ..onUpdate = _onScaleUpdate
              ..onEnd = _onScaleEnd,
          ),
          DoubleTapGestureRecognizer: GestureRecognizerFactoryWithHandlers<DoubleTapGestureRecognizer>(
            () => DoubleTapGestureRecognizer(),
            (r) => r
              ..onDoubleTapDown = ((d) => _doubleTapAt = d.localPosition)
              ..onDoubleTap = _onDoubleTap,
          ),
          TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
            () => TapGestureRecognizer(),
            (r) => r.onTapUp = _onTapUp,
          ),
        },
        child: ClipRect(
          child: ColoredBox(
            color: widget.background,
            child: Stack(children: [..._pages(), ..._indicators()]),
          ),
        ),
      );
    });
  }

  List<Widget> _pages() {
    final size = _pageSize(_index);
    final content = size * _scale;
    final rx = _rangeX, ry = _rangeY;
    final left = centringInset(content.width, _vp.width) - rx.clamp(_x) + (rx.hasRange ? visualStretch(overscrollOf(_x, rx)) : 0);
    final top = centringInset(content.height, _vp.height) - ry.clamp(_y) + visualStretch(overscrollOf(_y, ry));
    return [
      Positioned(
        left: left,
        top: top,
        width: content.width,
        height: content.height,
        child: _PageImage(
          key: ValueKey(_index),
          source: widget.source,
          index: _index,
          decodeWidth: size.width * _decodeScale,
        ),
      ),
    ];
  }

  /// The pull-to-turn arrows: pulling from the left (overscroll < 0) shows
  /// the left one (Python _apply_overscroll nav indicators).
  List<Widget> _indicators() {
    final pull = overscrollOf(_x, _rangeX);
    if (pull == 0 || _pinching) return const [];
    return [
      NavIndicator(
        key: ValueKey(pull < 0 ? 'nav-left' : 'nav-right'),
        left: pull < 0,
        pull: pull.abs(),
        threshold: _threshold,
        viewport: _vp,
      ),
    ];
  }
}

/// One page image, decoded for its on-screen width (re-decoded larger once
/// a zoom settles: the mipmap equivalent).
class _PageImage extends StatefulWidget {
  final PageSource source;
  final int index;

  /// Logical width the page is decoded for.
  final double decodeWidth;

  const _PageImage({super.key, required this.source, required this.index, required this.decodeWidth});

  @override
  State<_PageImage> createState() => _PageImageState();
}

class _PageImageState extends State<_PageImage> {
  PageImage? _page;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _page = widget.source.peek(widget.index);
    if (_page == null) {
      widget.source.page(widget.index).then((p) {
        if (mounted) setState(() => _page = p);
      }, onError: (Object e) {
        if (mounted) setState(() => _error = e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _page;
    if (_error != null) {
      return Center(child: Icon(Icons.broken_image_outlined, color: Colors.white.withValues(alpha: 0.5), size: 48));
    }
    if (p == null) {
      return const Center(child: SizedBox(width: 32, height: 32, child: CircularProgressIndicator(strokeWidth: 2)));
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final wanted = (widget.decodeWidth * dpr / kDecodeWidthStep).ceil() * kDecodeWidthStep;
    final decode = math.min(p.width, math.max(kDecodeWidthStep, wanted));
    return Image(
      image: ResizeImage(MemoryImage(p.bytes), width: decode, policy: ResizeImagePolicy.fit),
      fit: BoxFit.fill,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
  }
}

/// Size of the pull-to-turn circle and its distance from the screen edge
/// when fully in (Python NavIndicator _size, _margin).
const double kNavIndicatorSize = 48;
const double kNavIndicatorMargin = 20;
const double kNavIndicatorIcon = 24;

/// The round arrow that slides in from a screen edge while pulling to turn
/// (Python components/nav_indicator.py). It is fully in, and switches to the
/// accent colour, once the pull reaches the turn threshold.
class NavIndicator extends StatelessWidget {
  /// Shown on the left edge (pulling from the left).
  final bool left;
  final double pull;
  final double threshold;
  final Size viewport;

  const NavIndicator({
    super.key,
    required this.left,
    required this.pull,
    required this.threshold,
    required this.viewport,
  });

  bool get active => pull >= threshold;

  @override
  Widget build(BuildContext context) {
    final size = UIConstants.s(kNavIndicatorSize);
    final margin = UIConstants.s(kNavIndicatorMargin);
    final progress = math.min(pull / threshold, 1.0);
    // Slides in from off-screen by up to its size plus the margin.
    final shown = progress * (size + margin);
    final scheme = Theme.of(context).colorScheme;
    final base = active ? scheme.primary : scheme.surfaceContainerHighest;
    return Positioned(
      left: left ? shown - size : viewport.width - shown,
      top: (viewport.height - size) / 2,
      width: size,
      height: size,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: base.withValues(alpha: progress * 0.9)),
          child: Icon(
            left ? Icons.chevron_left : Icons.chevron_right,
            size: UIConstants.s(kNavIndicatorIcon),
            // Python draws the icon unfaded, in text_primary / text_secondary.
            color: active ? scheme.onSurface : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
