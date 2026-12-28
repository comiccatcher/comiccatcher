// How the reader responds, per input device. Desktop devices (mouse,
// trackpad, keyboard) start from the Python reader's values; touch starts
// as a copy and is tuned separately on phones, so changing one never moves
// the other. The profile is chosen per gesture from the device that made
// it, not from the platform: a mouse on a tablet behaves as a mouse, a
// finger on a Linux touchscreen as touch.
//
// port: ui/base_reader.py (OverscrollConstants, KineticConstants, ZOOM_STEP_*,
//       keyPressEvent step sizes, mouse vs trackpad pan lock)

import 'fit_zoom.dart';
import 'viewport_math.dart';

/// The device an input came from.
enum InputDevice { touch, mouse, trackpad, keyboard }

/// Device-neutral reader actions; input adapters map keys (and, later,
/// buttons or user bindings) to these.
enum ReaderAction {
  panRight,
  panLeft,
  panDown,
  panUp,
  pageDown,
  pageUp,
  stepForward,
  stepBack,
  zoomIn,
  zoomOut,
  fitPage,
  cycleFit,
  toggleChrome,
  exit,
  firstPage,
  lastPage,
  showHelp,
  showMenu,
  toggleFullScreen,
  showInfo,
  cycleFlow,
  cycleLayout, // L: single, two-page, automatic
  swapOffset, // O: shift two-page pairing by a page (this book only)
  // The previous / next book on the screen (left / right, mirrored
  // right-to-left), not in reading order.
  bookLeft,
  bookRight,
  // TV (a remote's Select): step through the zoom levels, as a
  // mouse's double click does, and back to fit.
  cycleZoom,
  // TV (a remote's Back): zoomed, back to fit; at fit, leave the reader.
  back,
}

class ReaderBehavior {
  /// Pull past the edge (logical px, before UI scaling) that turns the page
  /// on release.
  final double pullThreshold;

  /// Furthest the pull can build up (logical px, before UI scaling).
  final double maxStretch;

  /// Pan lock: a pan that began further than [edgeTolerance] from the edge
  /// it runs into does not turn the page.
  final bool panLock;
  final double edgeTolerance;

  /// Releasing a drag with speed keeps scrolling (kinetic momentum).
  final bool momentum;

  /// Width of each side tap zone as a share of the screen.
  final double tapSideFraction;

  /// Double tap zooms to this multiple of fit page (and back to fit).
  final double doubleTapZoom;

  /// Double click instead steps through kZoomLevels in the middle zone and
  /// does nothing in the side zones (Python _cycle_zoom, double-click
  /// handling).
  final bool doubleTapCyclesZoom;

  /// Single and double clicks are told apart by this wait (Python
  /// CLICK_GUARD_MS); null uses the platform's double-tap timeout.
  final Duration? clickGuard;

  /// With a clickGuard: how soon (doubleTapWindow) and how near
  /// (doubleTapDistance, logical px) a second click must come to make a
  /// double click. A window longer than the guard lets the first click act
  /// before a slow double click, as in Python (Qt's double-click interval).
  final Duration doubleTapWindow;
  final double doubleTapDistance;

  /// A side tap acts as the finger lifts, with no double tap there (so no
  /// zoom from a side, as in Chunky); only middle taps wait for a second.
  final bool sideTapsAtOnce;

  /// A side tap on a zoomed page first pans across it (smartStep), as the
  /// keys do; off, it always turns the page (Chunky). Continuous mode
  /// steps either way.
  final bool tapPansZoomed;

  /// One zoom step in / out (keys, Ctrl+wheel).
  final double zoomStepIn;
  final double zoomStepOut;

  /// One arrow-key pan as a share of the screen.
  final double panStepFraction;

  /// A sideways drag past the edge slides the page away to reveal the next
  /// (slideCompletes decides on release), with no pull indicator. Off, the
  /// Python pull: the page stays and a round arrow slides in.
  final bool slideTurn;

  /// A tap on a side zone turns (or steps); off, side taps do nothing (the
  /// middle still toggles the overlays). Touch mode's Tap Page-Turn.
  final bool tapTurns;

  /// A tap turn slides the page away (as a swipe does), rather than
  /// changing at once. Touch mode's Tap Page-Turn: Slide.
  final bool slideTaps;

  /// A sideways drag past the edge turns (by slideTurn's slide or the
  /// pull); off, a drag only pans, never past the edge. Touch mode's Swipe
  /// Page-Turn.
  final bool swipeTurns;

  /// Paged mode's drag past the edges, momentum and spring back follow the
  /// platform's scroll physics (Flutter's iOS-style BouncingScrollPhysics)
  /// rather than the Python pull's damping and kinetics.
  final bool platformPhysics;

  /// In continuous mode a step (side tap, Space) scrolls most of a screen
  /// (kContinuousStepFraction); off, it goes to the next page's top
  /// (Python's click). Wheel notches scroll in either case.
  final bool continuousStepScrolls;

  const ReaderBehavior({
    required this.pullThreshold,
    required this.maxStretch,
    required this.panLock,
    required this.edgeTolerance,
    required this.momentum,
    required this.tapSideFraction,
    required this.doubleTapZoom,
    this.doubleTapCyclesZoom = false,
    this.clickGuard,
    this.doubleTapWindow = kMouseDoubleClickWindow,
    this.doubleTapDistance = kMouseDoubleClickDistance,
    this.sideTapsAtOnce = false,
    this.tapPansZoomed = true,
    required this.zoomStepIn,
    required this.zoomStepOut,
    required this.panStepFraction,
    this.slideTurn = false,
    this.tapTurns = true,
    this.slideTaps = false,
    this.swipeTurns = true,
    this.platformPhysics = false,
    this.continuousStepScrolls = false,
  });

  ReaderBehavior copyWith({
    double? pullThreshold,
    double? maxStretch,
    bool? panLock,
    double? edgeTolerance,
    bool? momentum,
    double? tapSideFraction,
    double? doubleTapZoom,
    bool? doubleTapCyclesZoom,
    Duration? clickGuard,
    Duration? doubleTapWindow,
    double? doubleTapDistance,
    bool? sideTapsAtOnce,
    bool? tapPansZoomed,
    double? zoomStepIn,
    double? zoomStepOut,
    double? panStepFraction,
    bool? slideTurn,
    bool? tapTurns,
    bool? slideTaps,
    bool? swipeTurns,
    bool? platformPhysics,
    bool? continuousStepScrolls,
  }) =>
      ReaderBehavior(
        pullThreshold: pullThreshold ?? this.pullThreshold,
        maxStretch: maxStretch ?? this.maxStretch,
        panLock: panLock ?? this.panLock,
        edgeTolerance: edgeTolerance ?? this.edgeTolerance,
        momentum: momentum ?? this.momentum,
        tapSideFraction: tapSideFraction ?? this.tapSideFraction,
        doubleTapZoom: doubleTapZoom ?? this.doubleTapZoom,
        doubleTapCyclesZoom: doubleTapCyclesZoom ?? this.doubleTapCyclesZoom,
        clickGuard: clickGuard ?? this.clickGuard,
        doubleTapWindow: doubleTapWindow ?? this.doubleTapWindow,
        doubleTapDistance: doubleTapDistance ?? this.doubleTapDistance,
        sideTapsAtOnce: sideTapsAtOnce ?? this.sideTapsAtOnce,
        tapPansZoomed: tapPansZoomed ?? this.tapPansZoomed,
        zoomStepIn: zoomStepIn ?? this.zoomStepIn,
        zoomStepOut: zoomStepOut ?? this.zoomStepOut,
        panStepFraction: panStepFraction ?? this.panStepFraction,
        slideTurn: slideTurn ?? this.slideTurn,
        tapTurns: tapTurns ?? this.tapTurns,
        slideTaps: slideTaps ?? this.slideTaps,
        swipeTurns: swipeTurns ?? this.swipeTurns,
        platformPhysics: platformPhysics ?? this.platformPhysics,
        continuousStepScrolls: continuousStepScrolls ?? this.continuousStepScrolls,
      );
}

/// A mouse double click (Qt's defaults, which the Python reader gets: the
/// platform's 300 ms interval, as Flutter's kDoubleTapTimeout, and 5 px).
const Duration kMouseDoubleClickWindow = Duration(milliseconds: 300);
const double kMouseDoubleClickDistance = 5;

/// A middle finger tap waits Flutter's kDoubleTapTimeout for a second tap
/// (shorter felt too tight on a phone); the second may land as far off as
/// Flutter's kDoubleTapSlop. Side taps do not wait (sideTapsAtOnce).
const Duration kTouchDoubleTapWindow = Duration(milliseconds: 300);
const double kTouchDoubleTapDistance = 100;

/// Each side tap zone's share of the width on touch: narrower than thirds,
/// as in Chunky (25 % and 20 % felt too wide on a phone). Touch mode's Tap
/// Zone Width setting offers kTouchTapZones.
const double kTouchTapZone = 0.15;
const List<double> kTouchTapZones = [0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.35];

/// The saved Tap Zone Width, or the default when unset or not offered.
double parseTouchTapZone(double? saved) => kTouchTapZones.contains(saved) ? saved! : kTouchTapZone;

/// Python keyPressEvent: arrows pan viewport // 10.
const double kPythonPanStepFraction = 0.1;

/// Double tap zoom: kZoomLevels[2] (not a constant expression).
const double kDoubleTapZoomLevel = 2.5;

/// Python CLICK_ZONE_PCT: each side click zone's share of the width.
const double kPythonClickZone = 0.20;

/// Python CLICK_GUARD_MS: the wait that tells a single click from a double.
const Duration kPythonClickGuard = Duration(milliseconds: 150);

/// The Python reader's values. Its trackpad path has the pan lock
/// (_finalize_scroll_gesture); its mouse-drag path does not.
const ReaderBehavior kPythonBehavior = ReaderBehavior(
  pullThreshold: kPullThreshold,
  maxStretch: kMaxLogicalStretch,
  panLock: true,
  edgeTolerance: kEdgeTolerance,
  momentum: true,
  tapSideFraction: kDefaultTapSideFraction,
  doubleTapZoom: kDoubleTapZoomLevel,
  zoomStepIn: kZoomStepIn,
  zoomStepOut: kZoomStepOut,
  panStepFraction: kPythonPanStepFraction,
);

/// One profile per device.
class ReaderBehaviors {
  final ReaderBehavior touch;
  final ReaderBehavior mouse;
  final ReaderBehavior trackpad;
  final ReaderBehavior keyboard;

  const ReaderBehaviors({required this.touch, required this.mouse, required this.trackpad, required this.keyboard});

  ReaderBehavior of(InputDevice d) => switch (d) {
        InputDevice.touch => touch,
        InputDevice.mouse => mouse,
        InputDevice.trackpad => trackpad,
        InputDevice.keyboard => keyboard,
      };

  ReaderBehaviors copyWith({ReaderBehavior? touch, ReaderBehavior? mouse, ReaderBehavior? trackpad, ReaderBehavior? keyboard}) =>
      ReaderBehaviors(
        touch: touch ?? this.touch,
        mouse: mouse ?? this.mouse,
        trackpad: trackpad ?? this.trackpad,
        keyboard: keyboard ?? this.keyboard,
      );

  /// Desktop devices as in Python. Touch starts from the trackpad profile
  /// (with pan lock) and a swipe slides the page away (new in v2, asked for
  /// on phones); a tap turns at once.
  static final ReaderBehaviors standard = ReaderBehaviors(
    touch: kPythonBehavior.copyWith(
      slideTurn: true,
      continuousStepScrolls: true,
      tapSideFraction: kTouchTapZone,
      clickGuard: kTouchDoubleTapWindow,
      doubleTapWindow: kTouchDoubleTapWindow,
      doubleTapDistance: kTouchDoubleTapDistance,
      sideTapsAtOnce: true,
      tapPansZoomed: false,
      platformPhysics: true,
    ),
    // Python's mouse path: no pan lock, 20 % click zones, a 150 ms click
    // guard and double-click zoom cycling.
    mouse: kPythonBehavior.copyWith(
      panLock: false,
      tapSideFraction: kPythonClickZone,
      clickGuard: kPythonClickGuard,
      doubleTapCyclesZoom: true,
    ),
    trackpad: kPythonBehavior,
    // Space in continuous mode scrolls a screen, as in a browser.
    keyboard: kPythonBehavior.copyWith(continuousStepScrolls: true),
  );
}

/// Touch mode's Tap Page-Turn setting (modelled on Chunky; not in Python).
enum TapTurn {
  slide('slide', 'Slide'),
  immediate('immediate', 'Immediate'),
  disabled('disabled', 'Disabled');

  final String value;
  final String label;
  const TapTurn(this.value, this.label);

  static const TapTurn initial = immediate;
  static TapTurn parse(String? value) => values.firstWhere((t) => t.value == value, orElse: () => initial);
}

/// Touch mode's Swipe Page-Turn setting (modelled on Chunky; not in Python).
enum SwipeTurn {
  slide('slide', 'Slide'),
  disabled('disabled', 'Disabled');

  final String value;
  final String label;
  const SwipeTurn(this.value, this.label);

  static const SwipeTurn initial = slide;
  static SwipeTurn parse(String? value) => values.firstWhere((t) => t.value == value, orElse: () => initial);
}

/// The standard behaviours with Touch mode's page-turn settings applied to
/// the touch profile.
ReaderBehaviors touchModeBehaviors({required TapTurn tap, required SwipeTurn swipe, double tapZone = kTouchTapZone}) =>
    ReaderBehaviors.standard.copyWith(
        touch: ReaderBehaviors.standard.touch.copyWith(
            tapTurns: tap != TapTurn.disabled,
            slideTaps: tap == TapTurn.slide,
            swipeTurns: swipe != SwipeTurn.disabled,
            tapSideFraction: tapZone));
