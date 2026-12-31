// The reader's state and every decision it makes: which page, fit and
// zoom, scroll position, pulls, page turns. Input adapters (touch/pointer
// gestures, keyboard) call its commands and say which device the input came
// from; the controller applies that device's ReaderBehavior. The viewport
// only draws what the controller exposes.
//
// All maths lives in core/reader (viewport_math, smart_pan, fit_zoom); this
// class adds state and animation.
//
// Two-page layout: what is shown is the spread containing the current page
// (core/reader/spreads.dart), laid out as one picture; fit, zoom, panning
// and turns all work on that picture. The current index is always the
// first page of its spread.
//
// Continuous layout: what is shown is the whole book as one strip
// (core/reader/continuous_strip.dart); fit, zoom, panning and momentum work
// on the strip, the current page is the one under the screen's centre, and
// there is no sideways pull or slide. Past either end of the strip a pull
// or turn offers the adjacent book.
//
// port: ui/base_reader.py (_apply_scroll_delta, _apply_overscroll,
//       _finalize_scroll_gesture, mouse release, keyPressEvent, wheel
//       events, _smart_scroll, _zoom, _set_fit_mode, _cycle_fit, _go_to,
//       _effective_layout, _compose_spread)


import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' show AxisDirection, BouncingScrollPhysics, FixedScrollMetrics, ScrollMetrics;

import '../../core/reader/continuous_strip.dart';
import '../../core/reader/fit_zoom.dart';
import '../../core/reader/reader_behavior.dart';
import '../../core/reader/smart_pan.dart';
import '../../core/reader/spreads.dart';
import '../../core/reader/viewport_math.dart';
import '../../data/reader/page_source.dart';
import '../style/ui_constants.dart';

/// Within this factor of fit, a pinch settles back to fit.
const double kSnapToFitFactor = 1.02;

/// A trackpad gesture becomes a pinch once its scale leaves 1 by this much
/// (Flutter reports every trackpad gesture with a scale, even a pure pan).
const double kTrackpadPinchSlop = 0.02;

const Duration kZoomAnimation = Duration(milliseconds: 220);

/// TV: the zoom level capped to keep a portrait page's whole width on the
/// screen (its index in kZoomLevels), and the share of the screen's width
/// it then fills (a thin margin each side, as a modern page has there).
const int kTvWidthCappedLevel = 2;
const double kTvWidthCapFill = 0.95;

/// TV zoom centre: a move under this many pixels at a zoom level is no pan.
const double kZoomMarkSlop = 0.5;
const Duration kPanStepAnimation = Duration(milliseconds: 180);

/// The pull-to-turn arrow to draw: on the left edge or the right, how far
/// the pull has got, and the pull that turns the page.
typedef PullIndicator = ({bool left, double pull, double threshold});

class ReaderController extends ChangeNotifier {
  ReaderController({
    required PageSource source,
    required int index,
    required TickerProvider vsync,
    ReaderBehaviors? behaviors,
    this.rtl = false,
  })  : _source = source,
        _index = index,
        _anchor = index,
        _vsync = vsync,
        behaviors = behaviors ?? ReaderBehaviors.standard {
    _anim = AnimationController(vsync: vsync);
    _loadAndRefit(index);
  }

  final TickerProvider _vsync;
  PageSource _source;
  ReaderBehaviors behaviors;
  bool rtl;

  // Callbacks to the reader screen; the viewport keeps them current.
  ValueChanged<int>? onIndexChanged;
  VoidCallback? onToggleChrome;

  /// A turn was attempted past the first (false) or last (true) page.
  ValueChanged<bool>? onBoundary;

  /// The reader acted on the page: a turn or step that moved, any drag or
  /// pinch, a zoom, a fit change, a pan. Not a turn stopped at either end
  /// of the book.
  VoidCallback? onReadingAction;
  VoidCallback? onExit;

  /// TV: a tap of the remote's Select; true when the screen took it (the
  /// book offered opens), so the page doesn't zoom.
  bool Function()? onSelect;

  /// TV: the remote's Back ([ReaderAction.back]) is the screen's, which
  /// puts away what is up first; null: back to fit, else [onExit].
  VoidCallback? onBack;

  /// Actions the screen owns (help, menu, full screen).
  ValueChanged<ReaderAction>? onScreenAction;

  // Two-page layout (the screen keeps them current).
  PageLayout _layout = PageLayout.single;
  bool _firstPageIsCover = true;
  bool _offsetSwapped = false;

  int _index;

  /// The page last gone to (opened at, turned or jumped to). A change of
  /// pairing shows the spread holding it, so switching layout or offset and
  /// back returns to the same place instead of drifting.
  int _anchor;
  Size _vp = Size.zero;
  FitMode _fit = FitMode.fitPage;

  /// The last fit mode chosen or settled on (not a custom zoom): where a
  /// page change returns to under [resetZoomOnTurn].
  FitMode _chosenFit = FitMode.fitPage;

  /// A page change drops a custom zoom for [_chosenFit]; off, the zoom
  /// (as a multiple of fit page) carries to the next page (Python).
  bool resetZoomOnTurn = false;
  double _scale = 1;

  /// Zoom as a multiple of fit page, kept across pages in custom zoom.
  double _zoomOverFit = 1;

  /// Position in kZoomLevels for double-click zoom cycling (0 = fit page).
  int _zoomCycle = 0;

  /// TV mode (not in Python): the zoom centre, a point on this page (in
  /// the page's own pixels). A pan at any zoom level sets it: the point
  /// then in the screen's middle. Each level of the cycle puts it in the
  /// screen's middle, within the page's edges; only a pan changes it, so
  /// the levels land in the same places every time round (none worked
  /// back from a level pushed in at an edge). Until the first pan, a zoom
  /// starts from the top corner where reading starts. Another page
  /// forgets it.
  bool tv = false;
  Offset? _zoomCentre;

  /// TV: where the current zoom settled (any pan since moves from it).
  Offset? _zoomArrived;

  /// Leaving the current level: a pan there sets the zoom centre.
  void _noteZoomCentre() {
    if (!zoomed) return;
    final arrived = _zoomArrived;
    if (arrived != null && (Offset(_x, _y) - arrived).distance <= kZoomMarkSlop) return;
    final size = contentSize(_index);
    _zoomCentre = Offset(
      (_vp.width / 2 + _x - centringInset(size.width * _scale, _vp.width)) / _scale,
      (_vp.height / 2 + _y - centringInset(size.height * _scale, _vp.height)) / _scale,
    );
  }

  /// TV: the scroll position that puts [centre] in the screen's middle at
  /// [scale], within the page's edges.
  Offset _centredAt(Offset centre, double scale) {
    final size = contentSize(_index) * scale;
    // (A page narrower than the screen has no range: centred, at 0.)
    double axis(double c, double content, double viewport) =>
        AxisRange.of(content, viewport).clamp(c * scale - viewport / 2);
    return Offset(axis(centre.dx, size.width, _vp.width), axis(centre.dy, size.height, _vp.height));
  }

  void _forgetZoomCentre() {
    _zoomCentre = null;
    _zoomArrived = null;
  }

  /// Logical scroll position; may lie past the range while pulling.
  double _x = 0, _y = 0;

  /// Scale pages are decoded for (changes only when a zoom settles).
  double _decodeScale = 1;

  // Gesture state.
  InputDevice _device = InputDevice.touch;
  bool _pinching = false;
  double _startScale = 1;
  double? _startX;
  Offset _lastFocal = Offset.zero;

  final EdgeBumper _bumper = EdgeBumper();
  late final AnimationController _anim;
  VoidCallback? _animTick;
  Ticker? _fling;
  bool _disposed = false;

  /// The page a slide turn is animating towards (touch): shown at once if
  /// anything interrupts the slide.
  int? _slidingTo;

  /// That slide's travel: from where the page starts to where it ends.
  double _slideFrom = 0, _slideTo = 0;

  /// Continuous layout: the strip as laid out from the page sizes known so
  /// far (null until needed again after one changes), and the pages being
  /// loaded for it.
  StripLayout? _strip;
  double? _stripNatural;
  final Set<int> _stripLoading = {};

  /// Forgets the strip's layout (page sizes changed, another book).
  void _dropStrip() {
    _strip = null;
    _stripNatural = null;
  }

  // ---- Public state --------------------------------------------------------

  int get index => _index;
  PageSource get source => _source;
  FitMode get fit => _fit;
  bool get zoomed => _scale > _minScale * kSnapToFitFactor;

  /// Back to fit (at [at], else the centre) if zoomed; false if not.
  bool unzoom({Offset? at}) {
    if (!zoomed) return false;
    _noteZoomCentre();
    _animateZoom(_minScale, at ?? _vp.center(Offset.zero), fit: FitMode.fitPage);
    return true;
  }


  set source(PageSource s) {
    if (identical(s, _source)) return;
    _source = s;
    _dropStrip();
    _stripLoading.clear();
    _loadAndRefit(_index);
  }

  /// The behaviour of the device driving the current (or last) gesture.
  ReaderBehavior get _b => behaviors.of(_device);

  // ---- Two-page layout --------------------------------------------------------

  /// The pairing for the current layout and screen.
  SpreadPairing get pairing => pairingFor(
        layout: _layout,
        viewportWidth: _vp.width,
        viewportHeight: _vp.height,
        total: _source.pageCount,
        firstPageIsCover: _firstPageIsCover,
        offsetSwapped: _offsetSwapped,
      );

  /// The pages shown now.
  Spread get spread => pairing.spreadAt(_index);

  bool get continuous => _layout == PageLayout.continuous;

  /// The screen's layout settings. A change that moves the current page into
  /// another spread realigns to that spread's first page.
  void setLayout(PageLayout layout, {required bool firstPageIsCover, required bool offsetSwapped}) {
    if (layout == _layout && firstPageIsCover == _firstPageIsCover && offsetSwapped == _offsetSwapped) return;
    _layout = layout;
    _firstPageIsCover = firstPageIsCover;
    _offsetSwapped = offsetSwapped;
    _realign();
  }

  /// After the pairing changed (layout, screen shape): shows the spread
  /// holding the anchor page, refitted for the new picture. Called while
  /// building, so the screen hears of a new index after the frame.
  void _realign() {
    if (_vp == Size.zero) return;
    if (continuous) {
      // Entering the strip: the anchor page's top at the screen's top.
      _dropStrip(); // sizes may have loaded since it was last laid out
      _index = _anchor;
      _scale = _scaleFor(_index);
      _decodeScale = _scale;
      _scrollToPage(_anchor);
      _x = _rangeX.max / 2;
      _loadVisible();
      return;
    }
    final start = pairing.spreadStart(_anchor);
    if (start != _index) {
      _index = start;
      _bumper.reset();
      _reportAfterFrame();
    }
    _refit();
    _decodeScale = _scale;
    _loadAndRefit(_index);
  }

  // ---- Geometry ------------------------------------------------------------

  /// Screen (logical) pixels per image pixel of the current page.
  double get scale => _scale;

  /// Natural size of page [i]; a placeholder shape until it has loaded.
  Size pageSize(int i) {
    final p = _source.peek(i);
    if (p != null && p.width > 0 && p.height > 0) return Size(p.width.toDouble(), p.height.toDouble());
    return const Size(1000, 1000 * kDefaultPageAspect);
  }

  /// The spread containing page [i] laid out as one picture.
  SpreadLayout _layoutAt(int i) => layoutSpread([
        for (final p in pairing.spreadAt(i).pages) (width: pageSize(p).width, height: pageSize(p).height),
      ], rtl: rtl);

  /// Natural size of what is shown at page [i]: the page, its spread, or
  /// in continuous layout the whole strip.
  Size contentSize(int i) {
    if (continuous) return Size(_stripNaturalWidth, strip.height * _stripNaturalWidth);
    final l = _layoutAt(i);
    return Size(l.width, l.height);
  }

  double _fitPageFor(int i) => _scaleForMode(FitMode.fitPage, i);

  /// The scale [mode] gives what is shown at page [i] (fit page for custom).
  double _scaleForMode(FitMode mode, int i) {
    if (continuous) {
      return continuousFitScale(mode, _stripNaturalWidth, _vp.width, _vp.height) ??
          continuousFitPageScale(_stripNaturalWidth, _vp.width, _vp.height);
    }
    final s = contentSize(i);
    final page = fitPageScale(s.width, s.height, _vp.width, _vp.height);
    return mode == FitMode.custom ? page : (fitScale(mode, s.width, s.height, _vp.width, _vp.height) ?? page);
  }

  // ---- Continuous layout ---------------------------------------------------------

  /// The strip's natural width: its first page's (Python
  /// _continuous_strip_width), as when the strip was laid out.
  double get _stripNaturalWidth => _stripNatural ??= pageSize(0).width;

  /// The strip from the page sizes known so far (placeholders for the rest).
  StripLayout get strip => _strip ??= StripLayout([
        for (var i = 0; i < _source.pageCount; i++) pageSize(i).height / pageSize(i).width,
      ]);

  /// Logical px per strip unit on screen.
  double get _stripUnit => _stripNaturalWidth * _scale;

  /// The strip's pages on screen or within the lookahead, by where the
  /// strip is drawn ([box]).
  List<int> _stripPagesNear(Rect box) {
    final unit = box.width;
    if (unit <= 0) return const [];
    final ahead = _vp.height * kContinuousLookahead;
    return strip.pagesBetween((-box.top - ahead) / unit, (_vp.height - box.top + ahead) / unit);
  }

  /// The page under the screen's centre.
  int _centrePage() {
    final box = pageRect;
    return box.width <= 0 ? _index : strip.pageAt((_vp.height / 2 - box.top) / box.width);
  }

  /// Scrolls so page [i]'s top is at the screen's top (as far as the strip
  /// allows).
  void _scrollToPage(int i) => _y = _rangeY.clamp(strip.top(i) * _stripUnit);

  /// Loads the pages near the screen; each that arrives replaces its
  /// placeholder in the strip without moving what is on screen.
  void _loadVisible() {
    _source.prefetchAround(_index);
    for (final p in _stripPagesNear(pageRect)) {
      if (_source.peek(p) != null || !_stripLoading.add(p)) continue;
      _source.page(p).then((_) {
        _stripLoading.remove(p);
        if (_disposed || !continuous) return;
        _relayoutStrip();
        notifyListeners();
      }, onError: (_) {
        _stripLoading.remove(p); // shown as a broken page; tried again when next near
      });
    }
  }

  /// A page size became known: lay the strip out again, keeping the point
  /// at the screen's top where it was (StripLayout.carry).
  void _relayoutStrip() {
    final old = _strip;
    final unit = _stripUnit; // as laid out, before the new size
    final top = unit > 0 ? _rangeY.clamp(_y) / unit : 0.0;
    _dropStrip();
    _scale = _scaleFor(_index);
    _decodeScale = _scale;
    if (old != null) _y = strip.carry(old, top) * _stripUnit;
  }

  /// A step in continuous layout: most of a screen (touch, Space), or the
  /// next page's top (mouse click, as Python); past an end of the strip,
  /// the adjacent book.
  void _continuousStep(bool forward) {
    if (_b.continuousStepScrolls) return _continuousScroll(forward, _vp.height * kContinuousStepFraction);
    turn(forward);
  }

  /// Scrolls [by] down (forward) or up, animated; at that end of the strip,
  /// offers the adjacent book.
  void _continuousScroll(bool forward, double by) {
    final ry = _rangeY, y = ry.clamp(_y);
    if (forward ? y >= ry.max : y <= ry.min) {
      onBoundary?.call(forward);
      return;
    }
    onReadingAction?.call();
    _animatePanTo(_rangeX.clamp(_x), ry.clamp(y + (forward ? by : -by)));
  }

  /// In continuous layout the current page follows the scroll.
  @override
  void notifyListeners() {
    if (continuous && _vp != Size.zero && !_disposed) {
      final p = _centrePage();
      if (p != _index) {
        _index = _anchor = p;
        onIndexChanged?.call(p);
      }
      _loadVisible();
    }
    super.notifyListeners();
  }

  double get _minScale => _fitPageFor(_index);
  double get _maxScale => _minScale * kMaxZoomOverFit;

  Size get _content => contentSize(_index) * _scale;
  AxisRange get _rangeX => AxisRange.of(_content.width, _vp.width);
  AxisRange get _rangeY => AxisRange.of(_content.height, _vp.height);

  bool _hasPage(int i) => i >= 0 && i < _source.pageCount;

  /// Each page of the spread at [at] drawn within [box], in reading order.
  List<(int, Rect)> _pagesIn(int at, Rect box) {
    final l = _layoutAt(at);
    final k = l.width > 0 ? box.width / l.width : 0.0;
    final pages = pairing.spreadAt(at).pages;
    return [
      for (var j = 0; j < pages.length; j++)
        (pages[j], Rect.fromLTWH(box.left + l.lefts[j] * k, box.top, l.widths[j] * k, box.height)),
    ];
  }

  /// Where each page shown is drawn, in reading order (continuous: the
  /// strip's pages near the screen).
  List<(int, Rect)> get pageRects {
    final box = pageRect;
    if (!continuous) return _pagesIn(_index, box);
    final unit = box.width;
    final st = strip;
    return [
      for (final p in _stripPagesNear(box)) (p, Rect.fromLTWH(box.left, box.top + st.top(p) * unit, unit, st.heightOf(p) * unit)),
    ];
  }

  /// Logical width page [p] (of the spread at [at]) is shown at, at [scale].
  double _widthIn(int at, int p, double scale) {
    if (continuous) return _stripNaturalWidth * scale;
    final l = _layoutAt(at);
    final j = pairing.spreadAt(at).pages.indexOf(p);
    return (j < 0 ? pageSize(p).width : l.widths[j]) * scale;
  }

  /// Where the picture shown at [at] is drawn at [scale] and scroll
  /// position ([x], [y]), shifted by [dx], [dy].
  Rect _boxAt(int at, double scale, double x, double y, {double dx = 0, double dy = 0}) {
    final c = contentSize(at) * scale;
    final rx = AxisRange.of(c.width, _vp.width), ry = AxisRange.of(c.height, _vp.height);
    return Rect.fromLTWH(centringInset(c.width, _vp.width) - rx.clamp(x) + dx,
        centringInset(c.height, _vp.height) - ry.clamp(y) + dy, c.width, c.height);
  }

  /// Where the current page is drawn, including the stretch of a pull or
  /// the travel of a slide.
  Rect get pageRect {
    final rx = _rangeX;
    final over = overscrollOf(_x, rx);
    final double dx;
    if (continuous) {
      dx = 0; // no sideways pull
    } else if (_slidingTo != null) {
      dx = -over; // sliding away
    } else if (_b.slideTurn || rx.hasRange) {
      dx = _drawnStretch(over);
    } else {
      dx = 0; // Python pull: a page that fits the width stays put
    }
    return _boxAt(_index, _scale, _x, _y, dx: dx, dy: _drawnStretch(overscrollOf(_y, _rangeY)));
  }

  /// The on-screen shift for an overscroll: as it is under platform physics
  /// (which resist as the finger drags), else the Python damping.
  double _drawnStretch(double over) => _b.platformPhysics && !continuous ? -over : visualStretch(over);

  // ---- Platform physics (touch) -----------------------------------------------

  static const _platformPhysics = BouncingScrollPhysics();

  ScrollMetrics _metrics(double pixels, AxisRange r, double viewport, AxisDirection dir) => FixedScrollMetrics(
        minScrollExtent: r.min,
        maxScrollExtent: r.max,
        pixels: pixels,
        viewportDimension: viewport,
        axisDirection: dir,
        devicePixelRatio: 1,
      );

  /// One drag step on an axis under platform physics: resisted past the
  /// edges as a platform scroll view is.
  double _physicsDrag(double v, double delta, AxisRange r, double viewport, AxisDirection dir) =>
      delta == 0 ? v : v - _platformPhysics.applyPhysicsToUserOffset(_metrics(v, r, viewport, dir), delta);

  /// Release under platform physics: momentum and spring back on both
  /// axes ([velocity] is the finger's), as a platform scroll view settles.
  void _physicsRelease(Offset velocity) {
    final rx = _rangeX, ry = _rangeY;
    final sx = _platformPhysics.createBallisticSimulation(
        _metrics(_x, rx, _vp.width, AxisDirection.right), -velocity.dx);
    final sy = ry.hasRange
        ? _platformPhysics.createBallisticSimulation(_metrics(_y, ry, _vp.height, AxisDirection.down), -velocity.dy)
        : null;
    if (sx == null && sy == null) return;
    _stopMotion();
    _fling?.dispose();
    _fling = _vsync.createTicker((elapsed) {
      final t = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
      if (sx != null) _x = sx.x(t);
      if (sy != null) _y = sy.x(t);
      notifyListeners();
      if ((sx?.isDone(t) ?? true) && (sy?.isDone(t) ?? true)) {
        _fling?.stop();
        _x = _rangeX.clamp(_x);
        _y = _rangeY.clamp(_y);
        notifyListeners();
      }
    })
      ..start();
  }

  // ---- Slide turns (touch) -----------------------------------------------------

  /// Pan lock: the drag began away from the right ([pastMax]) or left edge
  /// of a pannable page, so running into that edge must not turn.
  bool _slideLocked(bool pastMax) {
    final b = _b;
    final rx = _rangeX, start = _startX;
    if (!b.panLock || !rx.hasRange || start == null) return false;
    final tol = UIConstants.s(b.edgeTolerance);
    return pastMax ? start < rx.max - tol : start > rx.min + tol;
  }

  /// The page beyond the right ([pastMax]) or left edge, or null at that
  /// end of the book.
  int? _neighbour(bool pastMax) {
    final pr = pairing;
    return pastMax != rtl ? pr.next(_index) : pr.prev(_index);
  }

  /// The page a slide past that edge reveals, or null.
  int? _slideTarget(bool pastMax) => _slideLocked(pastMax) ? null : _neighbour(pastMax);

  /// How far the page has slid past its edge (scroll sign), while a page
  /// lies beneath it; else null.
  double? get slideOffset {
    if (!_b.slideTurn || _pinching || continuous) return null;
    final over = overscrollOf(_x, _rangeX);
    if (over == 0 || _slideTarget(over > 0) == null) return null;
    return over;
  }

  /// The page(s) revealed beneath a slide turn, where they will land.
  ///
  /// Only once the turn is under way (released past the threshold, or a
  /// tap): while the finger still holds the page nothing shows beneath it,
  /// so a drag that springs back never flashes the next page.
  List<(int, Rect)> get underlayRects {
    final over = slideOffset;
    final target = _slidingTo;
    if (over == null || target == null) return const [];
    final forward = (over > 0) != rtl;
    final scale = _scaleFor(target);
    final c = contentSize(target) * scale;
    final rx = AxisRange.of(c.width, _vp.width), ry = AxisRange.of(c.height, _vp.height);
    final land = landingPosition(
      arrivedBack: !forward,
      h: ScrollAxis(rx.min, rx.min, rx.max),
      v: ScrollAxis(ry.min, ry.min, ry.max),
      rtl: rtl,
    );
    return _pagesIn(target, _boxAt(target, scale, land.x, land.y));
  }

  /// While a slide turn animates, how far the page's background has slid
  /// with it (negative: to the left), else null. As in Chunky, the page
  /// alone follows a drag, but the turn slides the whole screen away: the
  /// background starts from where it is and leaves with the page.
  double? get slideBackdropShift {
    final span = _slideTo - _slideFrom;
    if (_slidingTo == null || span == 0) return null;
    final done = ((_x - _slideFrom) / span).clamp(0.0, 1.0);
    return -span.sign * done * _vp.width;
  }

  /// Slides the page fully off past the right edge ([pastMax]) or the left
  /// one, then shows [target].
  void _slideOff(bool pastMax, int target) {
    final rx = _rangeX;
    // From where the page is drawn (a Python pull shows damped).
    final from = _slideFrom = rx.clamp(_x) - _drawnStretch(overscrollOf(_x, rx));
    final to = _slideTo = pastMax ? rx.max + _vp.width : rx.min - _vp.width;
    final forward = pastMax != rtl;
    _animate(kSlideTurnDuration, (t) => _x = from + (to - from) * t, then: () {
      if (_slidingTo != target) return;
      _slidingTo = null;
      _show(target, arrivedBack: !forward);
    });
    // Set after _animate, whose _stopMotion would otherwise land it now.
    _slidingTo = target;
  }

  /// A tap turn that slides: the page slides off in the reading direction.
  void _slideTurn(bool forward) {
    final pastMax = forward != rtl;
    final target = _slideTarget(pastMax);
    if (target == null) return turn(forward); // the end of the book
    onReadingAction?.call();
    _x = _rangeX.clamp(_x);
    _slideOff(pastMax, target);
  }

  /// Logical width to decode page [p] of the current spread at.
  double decodeWidthOf(int p) => _widthIn(_index, p, _decodeScale);

  /// Logical width page [p] will be decoded at when turned to (its
  /// spread's scale in the current fit mode or zoom).
  double landingDecodeWidth(int p) {
    final at = pairing.spreadStart(p);
    return _widthIn(at, p, _scaleFor(at));
  }

  /// The pages of the spreads either side of the current one (continuous:
  /// those just beyond the laid-out stretch).
  List<int> get neighbourPages {
    if (continuous) {
      final near = _stripPagesNear(pageRect);
      if (near.isEmpty) return const [];
      return [if (near.last + 1 < _source.pageCount) near.last + 1, if (near.first > 0) near.first - 1];
    }
    final pr = pairing;
    final next = pr.next(_index), prev = pr.prev(_index);
    return [
      if (next != null) ...pr.spreadAt(next).pages,
      if (prev != null) ...pr.spreadAt(prev).pages,
    ];
  }

  /// The pull-to-turn arrow, or null when there is no horizontal pull.
  /// Pulling from the left (overscroll < 0) shows the left arrow.
  PullIndicator? get pullIndicator {
    final pull = overscrollOf(_x, _rangeX);
    if (pull == 0 || _pinching || _b.slideTurn || continuous) return null;
    return (left: pull < 0, pull: pull.abs(), threshold: UIConstants.s(_b.pullThreshold));
  }

  // ---- Layout ----------------------------------------------------------------

  /// The viewport's size; rotation or resize keeps the page and refits.
  void setViewport(Size vp) {
    if (vp == _vp) return;
    final first = _vp == Size.zero;
    final pairedBefore = first ? null : pairing.paired;
    _vp = vp;
    // Automatic layout may switch between one page and two.
    if (first || pairing.paired != pairedBefore) {
      _realign();
      return;
    }
    _refit();
  }

  /// Scale for the current fit mode (custom keeps the zoom over fit).
  double _scaleFor(int i) {
    if (_fit == FitMode.custom) return _fitPageFor(i) * _zoomOverFit;
    return _scaleForMode(_fit, i);
  }

  void _refit({bool arrivedBack = false}) {
    if (continuous) {
      // Resized: refit about the screen's centre, keeping the place.
      final target = _scaleFor(_index);
      _zoomFrom(_scale, _rangeX.clamp(_x), _rangeY.clamp(_y), target, _vp.center(Offset.zero));
      return;
    }
    _scale = _scaleFor(_index);
    final land = landingPosition(
      arrivedBack: arrivedBack,
      h: ScrollAxis(_x, _rangeX.min, _rangeX.max),
      v: ScrollAxis(_y, _rangeY.min, _rangeY.max),
      rtl: rtl,
    );
    _x = land.x;
    _y = land.y;
  }

  /// Loads the pages of the spread at [i]; refits as each arrives (its
  /// size replaces the placeholder shape).
  void _loadAndRefit(int i) {
    if (continuous) return _loadVisible();
    _source.prefetchAround(i);
    for (final p in pairing.spreadAt(i).pages) {
      if (_source.peek(p) != null) continue;
      _source.page(p).then((_) {
        if (_disposed || i != _index) return;
        _refit();
        notifyListeners();
      }, onError: (_) {});
    }
  }

  // ---- Page changes ----------------------------------------------------------

  void _show(int i, {required bool arrivedBack, bool report = true}) {
    _stopMotion();
    _bumper.reset();
    _anchor = i;
    if (pairing.spreadStart(i) != _index) _forgetZoomCentre();
    _index = pairing.spreadStart(i);
    if (continuous) {
      _scrollToPage(i);
      _loadVisible();
      notifyListeners();
      if (report) onIndexChanged?.call(_index);
      return;
    }
    if (resetZoomOnTurn && _fit == FitMode.custom) {
      _fit = _chosenFit;
      _zoomCycle = 0;
    }
    _refit(arrivedBack: arrivedBack);
    _decodeScale = _scale;
    _loadAndRefit(i);
    notifyListeners();
    if (report) onIndexChanged?.call(_index);
  }

  /// The parent shows page [i] (scrubber jump); not reported back, unless
  /// the page is inside a spread that starts earlier: then the spread's
  /// first page is, after the frame (the parent is building).
  void showFromParent(int i) {
    // Our own report of a realigned index coming back is not a jump.
    if (i == _index) return;
    final start = pairing.spreadStart(i);
    _anchor = i;
    if (start != _index) _show(i, arrivedBack: i < _index, report: false);
    if (start != i) _reportAfterFrame();
  }

  void _reportAfterFrame() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) onIndexChanged?.call(_index);
    });
  }

  /// Turns one page or spread, at once (Python _next / _prev). In
  /// continuous layout: to the next page's top; at that end of the strip,
  /// the adjacent book.
  void turn(bool forward) {
    final pr = pairing;
    var target = forward ? pr.next(_index) : pr.prev(_index);
    if (continuous) {
      final ry = _rangeY, y = ry.clamp(_y);
      if (forward ? y >= ry.max : y <= ry.min) target = null;
    }
    if (target == null) {
      onBoundary?.call(forward);
      _snapBack();
      return;
    }
    onReadingAction?.call();
    _show(target, arrivedBack: !forward);
  }

  void jumpTo(int i) {
    if (!_hasPage(i) || pairing.spreadStart(i) == _index) return;
    onReadingAction?.call();
    _show(i, arrivedBack: false);
  }

  /// A forward/back step (tap zone, wheel notch, Space): typewriter pan
  /// when the page is larger than the screen, else a page turn.
  void step(bool forward) {
    if (continuous) return _continuousStep(forward);
    final fitsScreen = !_rangeX.hasRange && !_rangeY.hasRange;
    final r = smartStep(
      forward: forward,
      fit: fitsScreen ? FitMode.fitPage : (_fit == FitMode.fitPage ? FitMode.custom : _fit),
      layout: effectiveLayout(_layout, _vp.width, _vp.height),
      h: ScrollAxis(_rangeX.clamp(_x), _rangeX.min, _rangeX.max),
      v: ScrollAxis(_rangeY.clamp(_y), _rangeY.min, _rangeY.max),
      viewportWidth: _vp.width,
      viewportHeight: _vp.height,
      rtl: rtl,
    );
    switch (r) {
      case PanTo(:final x, :final y):
        onReadingAction?.call();
        _animatePanTo(x, y);
      case TurnPage(:final forward):
        _tapTurn(forward);
      case PassThrough():
        break;
    }
  }

  // ---- Animation helpers -------------------------------------------------------

  /// A slide turn still running lands at once, so the next input acts on
  /// the new page (two quick taps turn twice). True if one landed.
  bool _landSlide() {
    final sliding = _slidingTo;
    if (sliding == null) return false;
    _slidingTo = null;
    _anim.stop();
    if (_animTick != null) _anim.removeListener(_animTick!);
    _animTick = null;
    _show(sliding, arrivedBack: sliding < _index);
    return true;
  }

  void _stopMotion() {
    if (_landSlide()) return;
    _anim.stop();
    if (_animTick != null) _anim.removeListener(_animTick!);
    _animTick = null;
    _fling?.stop();
  }

  void _animate(Duration d, void Function(double t) apply, {VoidCallback? then, Curve curve = Curves.easeOutQuad}) {
    _stopMotion();
    _anim.duration = d;
    final tick = _animTick = () {
      apply(curve.transform(_anim.value));
      notifyListeners();
    };
    _anim.addListener(tick);
    _anim.forward(from: 0).whenComplete(() {
      if (_disposed) return;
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

  /// Sets the scale to [s] keeping [focal] still, measured from the scale
  /// and scroll position ([s0], [x0], [y0]) the zoom started from.
  void _zoomFrom(double s0, double x0, double y0, double s, Offset focal) {
    final size = contentSize(_index);
    final inset0 = Offset(centringInset(size.width * s0, _vp.width), centringInset(size.height * s0, _vp.height));
    final inset = Offset(centringInset(size.width * s, _vp.width), centringInset(size.height * s, _vp.height));
    _scale = s;
    _x = _rangeX.clamp(zoomScroll(
        scroll: x0, oldScale: s0, newScale: s, focal: focal.dx, insetOld: inset0.dx, insetNew: inset.dx));
    _y = _rangeY.clamp(zoomScroll(
        scroll: y0, oldScale: s0, newScale: s, focal: focal.dy, insetOld: inset0.dy, insetNew: inset.dy));
  }

  /// A zoom has settled: remember it for the next pages and decode for it.
  void _zoomSettled(FitMode fit) {
    _fit = fit;
    if (fit != FitMode.custom) _chosenFit = fit;
    if (fit != FitMode.custom) _zoomCycle = 0;
    _zoomOverFit = _scale / _minScale;
    _decodeScale = _scale;
    _zoomArrived = Offset(_x, _y);
  }

  /// Animates to [target] scale keeping [focal] still.
  void _animateZoom(double target, Offset focal, {required FitMode fit}) {
    final s0 = _scale, x0 = _x, y0 = _y;
    _animate(kZoomAnimation, (t) => _zoomFrom(s0, x0, y0, s0 + (target - s0) * t, focal), then: () {
      _zoomSettled(fit);
      notifyListeners();
    });
  }

  void _snapBack() {
    final tx = _rangeX.clamp(_x), ty = _rangeY.clamp(_y);
    if (tx == _x && ty == _y) return;
    _animatePanTo(tx, ty, d: kSnapBack);
  }

  /// Python _on_kinetic_tick: momentum moves the logical position, which
  /// may run past the edges (up to the stretch limit, where that axis
  /// stops); past an edge it slows with the overscroll friction instead of
  /// the normal decay. Once slow, anything past an edge springs back.
  void _startFling(Offset velocity) {
    // Scroll moves against the finger.
    final fx = KineticFling(-velocity.dx), fy = KineticFling(-velocity.dy);
    if (fx.done && fy.done) return _snapBack();
    _stopMotion();
    final maxLogical = UIConstants.s(_b.maxStretch);
    var last = Duration.zero;
    _fling?.dispose();
    _fling = _vsync.createTicker((elapsed) {
      final dt = elapsed - last;
      last = elapsed;
      final rx = _rangeX, ry = _rangeY;
      _x += fx.step(dt, overscrolled: overscrollOf(_x, rx).abs() > 1);
      // As with dragging, there is no vertical stretch without a range.
      _y = ry.hasRange ? _y + fy.step(dt, overscrolled: overscrollOf(_y, ry).abs() > 1) : ry.min;
      if (_x < rx.min - maxLogical || _x > rx.max + maxLogical) {
        _x = _x.clamp(rx.min - maxLogical, rx.max + maxLogical).toDouble();
        fx.velocity = 0;
      }
      if (_y < ry.min - maxLogical || _y > ry.max + maxLogical) {
        _y = _y.clamp(ry.min - maxLogical, ry.max + maxLogical).toDouble();
        fy.velocity = 0;
      }
      notifyListeners();
      if (fx.done && fy.done) {
        _fling?.stop();
        _snapBack();
      }
    })
      ..start();
  }

  // ---- Commands: drags and pinches -----------------------------------------------

  /// A drag or pinch begins. [pointerCount] as the gesture reports it
  /// (Flutter counts any trackpad gesture as two pointers).
  void gestureStart(InputDevice device, Offset focal, int pointerCount) {
    _stopMotion();
    _bumper.reset();
    _device = device;
    _pinching = device == InputDevice.touch && pointerCount >= 2;
    _startScale = _scale;
    _startX = _x;
    _lastFocal = focal;
  }

  void gestureUpdate(Offset focal, double scale, int pointerCount) {
    final delta = focal - _lastFocal;
    _lastFocal = focal;
    if (_device == InputDevice.trackpad ? (scale - 1).abs() > kTrackpadPinchSlop : pointerCount >= 2) {
      _pinching = true;
    }
    onReadingAction?.call();
    if (_pinching) {
      final size = contentSize(_index);
      final s0 = _scale;
      final s1 = rubberBandScale(_startScale * scale, _minScale, _maxScale);
      final i0 = Offset(centringInset(size.width * s0, _vp.width), centringInset(size.height * s0, _vp.height));
      final i1 = Offset(centringInset(size.width * s1, _vp.width), centringInset(size.height * s1, _vp.height));
      _scale = s1;
      _x = zoomScroll(scroll: _x, oldScale: s0, newScale: s1, focal: focal.dx, insetOld: i0.dx, insetNew: i1.dx) -
          delta.dx;
      _y = zoomScroll(scroll: _y, oldScale: s0, newScale: s1, focal: focal.dy, insetOld: i0.dy, insetNew: i1.dy) -
          delta.dy;
    } else if (continuous) {
      // The strip: sideways only within the range; past either end it
      // stretches (the adjacent book on release).
      _x = dragAxis(_x, delta.dx, _rangeX, allowOverscroll: false);
      _y = dragAxis(_y, delta.dy, _rangeY, allowOverscroll: true, maxLogical: UIConstants.s(_b.maxStretch));
    } else {
      // Horizontally the pull builds up even when the page fits the width
      // (it drives the page turn); vertically only where there is a range.
      final maxLogical = UIConstants.s(_b.maxStretch);
      if (!_b.swipeTurns) {
        // No swipe turns: pan within the page only, so a release has
        // nothing past the edge to turn on.
        _x = dragAxis(_x, delta.dx, _rangeX, allowOverscroll: false);
      } else if (_b.platformPhysics) {
        _x = _physicsDrag(_x, delta.dx, _rangeX, _vp.width, AxisDirection.right);
      } else {
        _x = dragAxis(_x, delta.dx, _rangeX, allowOverscroll: true, maxLogical: maxLogical);
      }
      _y = !_rangeY.hasRange
          ? _rangeY.min
          : _b.platformPhysics
              ? _physicsDrag(_y, delta.dy, _rangeY, _vp.height, AxisDirection.down)
              : dragAxis(_y, delta.dy, _rangeY, allowOverscroll: true, maxLogical: maxLogical);
    }
    notifyListeners();
  }

  /// The gesture ends with [velocity] (px/s).
  void gestureEnd(Offset velocity) {
    // A pinch, or a drag left by one (one finger lifted first stops its
    // spring back), settles the zoom within the limits.
    if (_pinching || _scale < _minScale || _scale > _maxScale) {
      _pinching = false;
      final target = _scale.clamp(_minScale, _maxScale).toDouble();
      final toFit = target <= _minScale * kSnapToFitFactor;
      _animateZoom(toFit ? _minScale : target, _lastFocal, fit: toFit ? FitMode.fitPage : FitMode.custom);
      return;
    }
    final b = _b;
    if (continuous) {
      // Pulled past an end of the strip as far as a Python pull (damped as
      // it is): the adjacent book. Otherwise momentum, as for any drag.
      final over = overscrollOf(_y, _rangeY);
      if (over.abs() >= UIConstants.s(b.pullThreshold) * kPullDamping) {
        onBoundary?.call(over > 0);
        _snapBack();
      } else if (b.momentum) {
        _startFling(velocity);
      } else {
        _snapBack();
      }
      return;
    }
    if (b.slideTurn) {
      final over = overscrollOf(_x, _rangeX);
      // Only a flick turns (velocity.dx is the finger's; the scroll sign
      // is its opposite); a slower release springs back.
      if (over != 0 && !_slideLocked(over > 0) && slideCompletes(offset: over, velocity: -velocity.dx, across: velocity.dy)) {
        final target = _neighbour(over > 0);
        // At the end of the book: the next book; the page springs back.
        target == null ? turn((over > 0) != rtl) : _slideOff(over > 0, target);
        return;
      }
      // Not turning: momentum (or spring back) as for any drag.
      if (b.platformPhysics) {
        _physicsRelease(velocity);
      } else if (b.momentum) {
        _startFling(velocity);
      } else {
        _snapBack();
      }
      return;
    }
    // A long enough pull past the edge turns.
    final turnTo = pullTurn(
      overscroll: overscrollOf(_x, _rangeX),
      range: _rangeX,
      startValue: b.panLock ? _startX : null,
      threshold: UIConstants.s(b.pullThreshold),
      edgeTolerance: UIConstants.s(b.edgeTolerance),
    );
    if (turnTo != PageTurn.none) {
      // Pulling past the right edge (positive) reads as "next" for LTR.
      turn((turnTo == PageTurn.next) != rtl);
      return;
    }
    // Python mouse release: momentum when moving fast enough (even while
    // pulled past an edge), else spring back.
    if (b.momentum) {
      _startFling(velocity);
    } else {
      _snapBack();
    }
  }

  // ---- Commands: taps, wheel, zoom ------------------------------------------------

  void tap(Offset at, InputDevice device) {
    _landSlide();
    _device = device;
    _startX = null; // no drag: a tap slide is never pan-locked
    final zone = tapZoneAt(at.dx, _vp.width, rtl: rtl, sideFraction: _b.tapSideFraction);
    if (zone == TapZone.menu) {
      onToggleChrome?.call();
      return;
    }
    if (!_b.tapTurns) return;
    final forward = zone == TapZone.next;
    _b.tapPansZoomed || continuous ? step(forward) : _tapTurn(forward);
  }

  /// Whether [at] is in a side tap zone for [device].
  bool isSideTap(Offset at, InputDevice device) =>
      tapZoneAt(at.dx, _vp.width, rtl: rtl, sideFraction: behaviors.of(device).tapSideFraction) != TapZone.menu;

  /// A tap's page turn: sliding, or at once.
  void _tapTurn(bool forward) => _b.slideTaps ? _slideTurn(forward) : turn(forward);

  /// Zoom in on [at] by the device's double-tap level; when zoomed, back
  /// to fit. Devices with doubleTapCyclesZoom (the mouse) instead step
  /// through kZoomLevels in the middle zone and ignore the side zones.
  void doubleTap(Offset? at, InputDevice device) {
    _device = device;
    final focal = at ?? _vp.center(Offset.zero);
    final b = _b;
    if (b.doubleTapCyclesZoom) {
      final zone = tapZoneAt(focal.dx, _vp.width, rtl: rtl, sideFraction: b.tapSideFraction);
      if (zone != TapZone.menu) return;
      return _cycleZoomAt(focal);
    }
    onReadingAction?.call();
    if (zoomed) {
      _animateZoom(_minScale, focal, fit: FitMode.fitPage);
    } else {
      _animateZoom(_minScale * _b.doubleTapZoom, focal, fit: FitMode.custom);
    }
  }

  /// The next of kZoomLevels on [focal], after the last back to fit
  /// (port: _cycle_zoom).
  void _cycleZoomAt(Offset focal) {
    onReadingAction?.call();
    _noteZoomCentre();
    final next = cycleZoom(_zoomCycle, _minScale);
    final scale = tv ? _tvLevelScale(next.levelIndex, next.scale) : next.scale;
    final centre = _zoomCentre;
    if (tv && next.fit == FitMode.custom && centre != null) {
      _animateZoomTo(scale, _centredAt(centre, scale));
    } else {
      // TV, a page not yet panned: from the top, where reading starts.
      final start = tv && next.fit == FitMode.custom;
      _animateZoom(scale, start ? Offset(rtl ? _vp.width : 0, 0) : focal, fit: next.fit);
    }
    _zoomCycle = next.levelIndex;
  }

  /// TV: level [level]'s [scale], the width-capped level kept within the
  /// screen's width (a thin margin) where it would run past the sides:
  /// only where that falls between the level below and it (a wider
  /// portrait page; a modern one is narrower there, a landscape one wider
  /// than the screen already).
  double _tvLevelScale(int level, double scale) {
    if (level != kTvWidthCappedLevel) return scale;
    final cap = _vp.width * kTvWidthCapFill / contentSize(_index).width;
    final below = _minScale * kZoomLevels[level - 1];
    return cap > below && cap < scale ? cap : scale;
  }

  /// TV: animates to [scale] at scroll position [at] (the zoom centre's).
  void _animateZoomTo(double scale, Offset at) {
    final s0 = _scale, x0 = _x, y0 = _y;
    _animate(kZoomAnimation, (t) {
      _scale = s0 + (scale - s0) * t;
      _x = x0 + (at.dx - x0) * t;
      _y = y0 + (at.dy - y0) * t;
    }, then: () {
      _x = _rangeX.clamp(_x);
      _y = _rangeY.clamp(_y);
      _zoomSettled(FitMode.custom);
      notifyListeners();
    });
  }

  /// One mouse wheel notch: a smart step (Python _smart_scroll).
  void wheelStep(bool forward) {
    _device = InputDevice.mouse;
    _bumper.reset();
    if (continuous) return _continuousScroll(forward, _vp.height * kContinuousWheelFraction);
    step(forward);
  }

  /// Python's trackpad "basic emulation": a trackpad's smooth scroll with
  /// no gesture start or end (X11) pans by [delta], within the page: no
  /// rubber band, no page turn, no momentum.
  void scrollPan(Offset delta) {
    _stopMotion();
    _device = InputDevice.trackpad;
    _bumper.reset();
    onReadingAction?.call();
    _x = _rangeX.clamp(_x + delta.dx);
    _y = _rangeY.clamp(_y + delta.dy);
    notifyListeners();
  }

  /// Python _zoom: one step about [at] (the screen centre if null), never
  /// below fit page; zooming in from a fit mode switches to custom.
  void zoomStep(bool zoomIn, Offset? at, InputDevice device) {
    _stopMotion();
    onReadingAction?.call();
    _device = device;
    final b = _b;
    final r = zoomBy(current: _scale, factor: zoomIn ? b.zoomStepIn : b.zoomStepOut, minScale: _minScale, fit: _fit);
    _zoomFrom(_scale, _rangeX.clamp(_x), _rangeY.clamp(_y), r.scale, at ?? _vp.center(Offset.zero));
    _zoomSettled(r.fit);
    notifyListeners();
  }

  /// Python _set_fit_mode: applies [mode], scaling about the screen centre.
  void setFit(FitMode mode) {
    _stopMotion();
    onReadingAction?.call();
    final target = _scaleForMode(mode, _index);
    _zoomFrom(_scale, _rangeX.clamp(_x), _rangeY.clamp(_y), target, _vp.center(Offset.zero));
    _zoomSettled(mode);
    notifyListeners();
  }

  // ---- Commands: actions (keyboard, later buttons) -------------------------------

  /// Whether there is anything to pan across ([horizontal]) or down: the
  /// page (or strip) larger than the screen that way.
  bool canPan({required bool horizontal}) => (horizontal ? _rangeX : _rangeY).hasRange;

  /// Performs [action]; [zoomAt] anchors zoom actions (the mouse position,
  /// as Python's AnchorUnderMouse), else the screen centre. With [canTurn]
  /// false (TV: a held arrow) a pan stops at the edge rather than turning.
  void perform(ReaderAction action, {InputDevice device = InputDevice.keyboard, Offset? zoomAt, bool canTurn = true}) {
    _landSlide();
    _device = device;
    final stepX = _vp.width * _b.panStepFraction, stepY = _vp.height * _b.panStepFraction;
    switch (action) {
      case ReaderAction.panRight:
        return _keyPan(action, horizontal: true, delta: stepX, forward: !rtl, canTurn: canTurn);
      case ReaderAction.panLeft:
        return _keyPan(action, horizontal: true, delta: -stepX, forward: rtl, canTurn: canTurn);
      case ReaderAction.panDown:
        return _keyPan(action, horizontal: false, delta: stepY, forward: true, canTurn: canTurn);
      case ReaderAction.panUp:
        return _keyPan(action, horizontal: false, delta: -stepY, forward: false, canTurn: canTurn);
      case ReaderAction.pageDown:
        return _keyPan(action, horizontal: false, delta: _vp.height, forward: true, canTurn: canTurn);
      case ReaderAction.pageUp:
        return _keyPan(action, horizontal: false, delta: -_vp.height, forward: false, canTurn: canTurn);
      default:
        break;
    }
    // Any other action disarms the edge bumper.
    _bumper.reset();
    switch (action) {
      case ReaderAction.stepForward:
        step(true);
      case ReaderAction.stepBack:
        step(false);
      case ReaderAction.zoomIn:
        zoomStep(true, zoomAt, device);
      case ReaderAction.zoomOut:
        zoomStep(false, zoomAt, device);
      case ReaderAction.fitPage:
        setFit(FitMode.fitPage);
      case ReaderAction.cycleFit:
        setFit(_fit.nextInCycle);
      case ReaderAction.toggleChrome:
        onToggleChrome?.call();
      case ReaderAction.exit:
        onExit?.call();
      case ReaderAction.cycleZoom:
        _cycleZoomAt(zoomAt ?? _vp.center(Offset.zero));
      case ReaderAction.back:
        if (onBack case final back?) {
          back();
        } else if (!unzoom(at: zoomAt)) {
          onExit?.call();
        }
      case ReaderAction.firstPage:
        jumpTo(0);
      case ReaderAction.lastPage:
        jumpTo(_source.pageCount - 1);
      case ReaderAction.showHelp ||
            ReaderAction.showMenu ||
            ReaderAction.toggleFullScreen ||
            ReaderAction.showInfo ||
            ReaderAction.cycleFlow ||
            ReaderAction.cycleLayout ||
            ReaderAction.swapOffset ||
            ReaderAction.bookLeft ||
            ReaderAction.bookRight:
        onScreenAction?.call(action);
      default:
        break;
    }
  }

  /// Pan by [delta] along one axis, or at the edge go through the edge
  /// bumper (port: keyPressEvent arrow/page keys).
  void _keyPan(ReaderAction action,
      {required bool horizontal, required double delta, required bool forward, bool canTurn = true}) {
    _stopMotion();
    final range = horizontal ? _rangeX : _rangeY;
    final value = range.clamp(horizontal ? _x : _y);
    final canScroll = delta > 0 ? value < range.max : value > range.min;
    if (!canScroll && !canTurn) return; // at the edge: neither arm nor turn
    switch (_bumper.press(action, canScroll: canScroll, hasRange: range.hasRange)) {
      case BumperAction.scroll:
        onReadingAction?.call();
        if (horizontal) {
          _x = range.clamp(value + delta);
        } else {
          _y = range.clamp(value + delta);
        }
        notifyListeners();
      case BumperAction.armed:
        break;
      case BumperAction.turn:
        turn(forward);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _anim.dispose();
    _fling?.dispose();
    super.dispose();
  }
}
