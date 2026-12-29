// The one reader screen, for local comics and streamed OPDS books alike
// (see ReaderBook): the viewport, the overlays (reader_chrome.dart), the
// menu, help, full screen and progress.
//
// Overlays: not in Python, they stay until put away: any reading action
// (a turn, a drag, a zoom) does that, so there is no hiding by time (Python
// OVERLAY_HIDE_MS and its "Auto-Hide Controls" option left out);
// the middle tap / click and Enter toggle them. On desktop the mouse
// cursor hides after CURSOR_HIDE_MS without movement. On phones the
// system bars come and go with the overlays.
//
// Book info (I, or a tap on the title) and, when the book was opened from
// a list (a ReaderShelf), the next / previous book: at either end of the
// book a card offers it (tap it, or go on in the same direction), and
// [ / ] jump to it. The reader then reads that book in place.
//
// port: ui/base_reader.py (_bump_activity, _show_overlays, _hide_overlays,
//       _bump_cursor, _toggle_help, _toggle_fullscreen,
//       _update_settings_menu, slider handlers, _setup_reader, _show_page
//       counter, _handle_boundary, _jump_to_adjacent, _on_adjacent_clicked),
//       ui/app_layout.py (_on_reader_boundary_reached,
//       on_reader_transition_online / _local)

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'reader_labels.dart';
import '../../l10n/l10n.dart';
import '../keys/tv_focus.dart';
import '../window_title.dart';
import '../../core/platform/app_mode.dart';
import '../../core/reader/fit_zoom.dart';
import '../../core/reader/page_background.dart';
import '../../core/reader/reader_behavior.dart';
import '../../core/reader/spreads.dart';
import '../../data/providers.dart';
import '../../data/reader/page_source.dart';
import '../../data/reader/reader_book.dart';
import '../components/app_icon.dart';
import '../components/color_picker_dialog.dart';
import '../components/position_pill.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import '../style/window_size.dart';
import 'book_panels.dart';
import 'page_scrubber.dart';
import 'reader_background.dart';
import 'reader_chrome.dart';
import 'reader_viewport.dart';

/// Progress is written this long after the page last changed.
const Duration kProgressSaveDelay = Duration(seconds: 1);

/// Python CURSOR_HIDE_MS (below).

/// The page number shown briefly on a turn while the bars are hidden (not
/// in Python): how long that page number stays after the last turn, and its fade.
const Duration kPageNumberLinger = Duration(milliseconds: 1200);
const Duration kPageNumberFade = Duration(milliseconds: 200);

/// Its gap above the bottom edge (or the system's gesture bar).
const double kPageNumberMargin = 16;

/// How long a note (first page, a flow chosen...) stays.
const Duration kNoteLinger = Duration(milliseconds: 900);

/// The reader menu's border, in logical pixels.
const double kReaderMenuBorderWidth = 1;

/// A Tap Zone Width choice, e.g. "15%".
String tapZoneLabel(double zone) => '${(zone * 100).round()}%';

/// The phone's bars shown with the overlays: the status bar, not the
/// navigation bar.
const List<SystemUiOverlay> kReaderSystemBars = [SystemUiOverlay.top];

/// Not in Python (it shows and hides them at once): the overlays slide in
/// from the screen's edges and out again this fast (Chunky's feel).
const Duration kOverlaySlide = Duration(milliseconds: 400);
const Duration kCursorHide = Duration(milliseconds: 5000);

class ReaderScreen extends ConsumerStatefulWidget {
  final ReaderBook book;

  /// Right-to-left from the start; null: the saved reading flow.
  final bool? rtl;

  /// The books [book] was opened among, and its place there; without them
  /// there is no next / previous book.
  final ReaderShelf? shelf;
  final int? shelfIndex;

  /// The reader moved on to the book at [index] of [shelf] (the page that
  /// opened the reader follows it, as Python's detail view does).
  final void Function(int index, ReaderBook book)? onShelfMove;

  const ReaderScreen({
    super.key,
    required this.book,
    this.rtl,
    this.shelf,
    this.shelfIndex,
    this.onShelfMove,
  });

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> with SingleTickerProviderStateMixin {
  /// The book being read: [ReaderScreen.book], or one it moved on to.
  late ReaderBook _book = widget.book;
  late int? _shelfIndex = widget.shelfIndex;

  /// Counts openings, so a book left before it opened is not shown.
  int _opening = 0;

  PageSource? _source;
  Object? _error;
  int _index = 0;
  Timer? _saveTimer;

  /// The page number shown briefly on a turn (while the bars are hidden).
  bool _pageNumberShown = false;
  Timer? _pageNumberTimer;

  /// The short note showing (Python show_toast), and when it goes.
  String? _note;
  Timer? _noteTimer;

  // A new viewport for each book.
  var _viewportKey = GlobalKey<ReaderViewportState>();
  final _headerKey = GlobalKey();

  /// TV: where D-pad focus starts when the overlays show (the menu, and
  /// with it the reader's settings), and the scrubber, reachable from it.
  final FocusNode _menuFocus = FocusNode(debugLabel: 'reader menu button');
  final FocusNode _scrubFocus = FocusNode(debugLabel: 'reader scrubber');

  /// Right-to-left reading (Python _rtl), and continuous vertical reading
  /// (Python reader_flow continuous); R and the menu change them. In
  /// continuous flow the pages read top to bottom, whatever _rtl was.
  late bool _rtl;
  late bool _continuous;

  /// Display mode (Python _page_layout, saved as reader_layout); the first
  /// page shown alone in two-page layout (saved); the pairing shifted by a
  /// page for this book only (spread_offset_notes.md).
  late PageLayout _layout;
  late bool _firstPageIsCover;
  bool _offsetSwapped = false;

  // Python Background Color, Page Quality (saved) and Image Filters >
  // De-Yellow (for this reading session, as in Python).
  late BackgroundMode _bgMode;
  late Rgb _bgCustom;
  late PageQuality _quality;
  late TapTurn _tapTurn;
  late SwipeTurn _swipeTurn;
  late double _tapZone;
  late bool _resetZoom;
  bool _deYellow = false;

  /// The book info popup is up, hanging this far from the top (the
  /// header's height, once it is laid out).
  bool _info = false;
  double? _infoTop;

  /// The card offering the book [direction] (+1 / -1) places along the
  /// shelf, at [index].
  ({int direction, int index})? _adjacent;
  final _stackKey = GlobalKey();
  final _menuButtonKey = GlobalKey();
  final MenuController _menu = MenuController();

  /// TV: the menu's first entry, focused as it opens (opened from code, a
  /// MenuAnchor leaves the focus where it was).
  final FocusNode _menuFirst = FocusNode(debugLabel: 'reader menu first entry');
  late final SharedPreferences _prefs;

  // Overlays (Python _overlays_visible).
  // Not in Python: hidden when a book opens (Python shows them).
  bool _overlays = false;
  // Made in initState: a reader closed while opening never builds them,
  // and making one in dispose is not allowed.
  late final AnimationController _overlaySlide;
  late final Animation<double> _overlayCurve;

  // Scrubber: the page under a drag, whether dragging, and the preview.
  int? _scrubPage;
  bool _scrubDragging = false;
  ({int page, Offset anchor})? _preview;

  bool _help = false;
  bool _fullScreen = false;

  // Cursor (desktop).
  bool _cursorHidden = false;
  Timer? _cursorTimer;

  late final WindowTitle _windowTitle;

  // What the platform can do: hide the system bars (phones, tablets);
  // manage the window, e.g. full screen (desktop systems).
  bool get _systemBars =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
  bool get _windowed => !kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS);

  // Behaviour by interface mode (build watches it). TV reads from the sofa
  // by remote or controller: Touch's larger bars, Desktop's pointer
  // handling (a controller's trackpad drives a cursor), no finger settings.
  AppMode get _mode => ref.read(appModeProvider);
  ReaderChromeMetrics get _metrics => _mode == AppMode.desktop ? ReaderChromeMetrics.desktop : ReaderChromeMetrics.touch;

  /// Fingers on the page: Touch mode's page-turn settings apply.
  bool get _touchMode => _mode == AppMode.touch;
  ReaderViewportState? get _viewport => _viewportKey.currentState;

  @override
  void initState() {
    super.initState();
    _prefs = ref.read(sharedPreferencesProvider);
    _overlaySlide = AnimationController(vsync: this, duration: kOverlaySlide)
      // Gone once slid out.
      ..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && mounted) setState(() {});
      });
    _overlayCurve = CurvedAnimation(parent: _overlaySlide, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    // Desktop window title: "ComicCatcher - <book>" while reading.
    _windowTitle = ref.read(windowTitleProvider)..setBook(_book.title);
    final savedFlow = widget.rtl == null ? _prefs.getString(kSettingReaderFlow) : null;
    _rtl = widget.rtl ?? savedFlow == kReaderFlowRtl;
    _continuous = savedFlow == kReaderFlowContinuous;
    _layout = PageLayout.parse(_prefs.getString(kSettingReaderLayout));
    if (!PageLayout.cycle.contains(_layout)) _layout = PageLayout.single;
    _firstPageIsCover = _prefs.getBool(kSettingReaderFirstPageCover) ?? true;
    _bgMode = BackgroundMode.parse(_prefs.getString(kSettingReaderBgMode));
    _bgCustom = parseHexColor(_prefs.getString(kSettingReaderBgColor)) ?? kBlack;
    _quality = PageQuality.parse(_prefs.getString(kSettingReaderScaling));
    _tapTurn = TapTurn.parse(_prefs.getString(kSettingReaderTapTurn));
    _swipeTurn = SwipeTurn.parse(_prefs.getString(kSettingReaderSwipeTurn));
    _tapZone = parseTouchTapZone(_prefs.getDouble(kSettingReaderTapZone));
    _resetZoom = _prefs.getBool(kSettingReaderResetZoom) ?? false;
    _applySystemUi();
    _bumpCursor();
    if (_windowed) {
      windowManager.isFullScreen().then((v) {
        if (mounted) setState(() => _fullScreen = v);
      }, onError: (_) {});
    }
    _open();
  }

  Future<void> _open() async {
    final opening = ++_opening;
    try {
      final opened = await _book.open();
      if (!mounted || opening != _opening) {
        await opened.source.close();
        return;
      }
      setState(() {
        _source = opened.source;
        _index = opened.startIndex;
      });
    } catch (e) {
      if (mounted && opening == _opening) setState(() => _error = e);
    }
  }

  // ---- Next / previous book -----------------------------------------------------------

  /// Python _handle_boundary: past the last (first) page, the card for the
  /// next (previous) book; going on the same way opens it. Without one, a
  /// note that this is the last (first) page.
  void _onBoundary(bool atEnd) {
    final direction = atEnd ? 1 : -1;
    final target = _neighbour(direction);
    if (target == null) {
      _showNote(atEnd ? context.l10n.readerLastPage : context.l10n.readerFirstPage);
      return;
    }
    if (_adjacent?.index == target) {
      _switchTo(target);
      return;
    }
    // Not in Python: the overlays stay as they are (Python shows them).
    setState(() {
      _info = false;
      _adjacent = (direction: direction, index: target);
    });
  }

  int? _neighbour(int direction) {
    final shelf = widget.shelf;
    final at = _shelfIndex;
    return shelf == null || at == null ? null : shelf.neighbour(at, direction);
  }

  /// Python _jump_to_adjacent ([ and ]): the book on that side of the
  /// screen, at once. Right-to-left, the next book is on the left.
  void _jumpBook(bool right) {
    final target = _neighbour(right != _flowRtl ? 1 : -1);
    if (target != null) _switchTo(target);
  }

  /// Python on_reader_transition_*: reads the shelf's book at [index] in
  /// place of this one.
  void _switchTo(int index) {
    final next = widget.shelf!.bookAt(index).book();
    _saveTimer?.cancel();
    _saveProgress();
    final oldSource = _source;
    final oldBook = _book;
    setState(() {
      _book = next;
      _shelfIndex = index;
      _source = null;
      _error = null;
      _index = 0;
      _scrubPage = null;
      _preview = null;
      _info = false;
      _adjacent = null;
      _offsetSwapped = false;
      _viewportKey = GlobalKey<ReaderViewportState>();
    });
    oldSource?.close();
    oldBook.close();
    _windowTitle.setBook(next.title);
    widget.onShelfMove?.call(index, next);
    _open();
  }

  // ---- Book info ------------------------------------------------------------------------

  /// I, or a tap on the title: Python shows the overlays and the popup.
  void _toggleInfo() {
    _showOverlays();
    setState(() {
      _adjacent = null;
      _info = !_info;
    });
    // The header may only now be coming back: measure it once laid out.
    _measureHeader();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureHeader());
  }

  void _measureHeader() {
    final box = _headerKey.currentContext?.findRenderObject() as RenderBox?;
    if (!mounted || box == null || !box.hasSize || box.size.height == _infoTop) return;
    setState(() => _infoTop = box.size.height);
  }

  bool get _panelUp => _info || _adjacent != null;

  void _closePanels() {
    setState(() {
      _info = false;
      _adjacent = null;
    });
    _viewport?.requestFocus();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _pageNumberTimer?.cancel();
    _noteTimer?.cancel();
    _overlaySlide.dispose();
    _menuFocus.dispose();
    _menuFirst.dispose();
    _scrubFocus.dispose();
    _cursorTimer?.cancel();
    _saveProgress();
    _source?.close();
    _book.close();
    _windowTitle.setBook(null);
    if (_systemBars) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ---- Overlays ----------------------------------------------------------------

  /// The phone's own bars: with the overlays, only the status bar (time,
  /// battery); without them, none (an edge swipe shows them for a while).
  void _applySystemUi() {
    if (!_systemBars) return;
    if (_overlays) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: kReaderSystemBars);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _setOverlays(bool visible) {
    if (_overlays == visible) return;
    setState(() {
      _overlays = visible;
      if (!visible) _preview = null;
      if (visible) _pageNumberShown = false; // the bar shows it
    });
    visible ? _overlaySlide.forward() : _overlaySlide.reverse();
    _applySystemUi();
    // TV: the D-pad moves between the bars' buttons while they show, and
    // turns pages again once they hide.
    if (_mode == AppMode.tv) {
      if (visible) {
        // Not while Select is held (the hold that showed them would press
        // the menu button).
        WidgetsBinding.instance.addPostFrameCallback((_) => afterTvSelectReleased(() {
              if (mounted && _overlays) _menuFocus.requestFocus();
            }));
      } else {
        _viewport?.requestFocus();
      }
    }
  }

  /// TV: the bars are worked by D-pad focus (a focused button is ringed,
  /// by the app's TV theme); Back (Esc) hides the overlays.
  Widget _tvBar(Map<String, Color> colors, Widget bar) {
    if (_mode != AppMode.tv) return bar;
    return Actions(
      actions: {
        DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) {
          _setOverlays(false);
          return null;
        }),
      },
      child: bar,
    );
  }

  /// TV: the scrubber takes D-pad focus (ringed); Left and Right go to the
  /// spread before or after (mirrored right to left), held to run through.
  Widget _tvScrubber(PageSource s, Map<String, Color> colors, Widget scrubber) {
    if (_mode != AppMode.tv) return scrubber;
    return Focus(
      focusNode: _scrubFocus,
      onKeyEvent: (node, e) {
        if (e is KeyUpEvent) return KeyEventResult.ignored;
        final right = e.logicalKey == LogicalKeyboardKey.arrowRight;
        if (!right && e.logicalKey != LogicalKeyboardKey.arrowLeft) return KeyEventResult.ignored;
        final pairing = _pairing(s);
        final to = right != _flowRtl ? pairing.next(_index) : pairing.prev(_index);
        if (to != null) _onIndexChanged(to);
        return KeyEventResult.handled;
      },
      child: ListenableBuilder(
        listenable: _scrubFocus,
        builder: (context, child) => DecoratedBox(
          decoration: BoxDecoration(
            border: _scrubFocus.hasFocus
                ? Border.all(color: colors['brand_primary']!, width: UIConstants.s(kTvFocusRingWidth))
                : null,
            borderRadius: BorderRadius.circular(UIConstants.s(kTvFocusRingRadius)),
          ),
          child: child,
        ),
        child: scrubber,
      ),
    );
  }

  /// Python _bump_activity's showing of the overlays (no timer here).
  void _showOverlays() {
    if (!_overlays) _setOverlays(true);
  }

  /// Not in Python: any reading action (a turn, a step, a drag, a zoom)
  /// hides the overlays at once (not while the scrubber is dragged or a
  /// panel is up).
  void _onReadingAction() {
    if (!_overlays || _scrubDragging || _panelUp) return;
    _setOverlays(false);
  }

  /// An overlay bar sliding in from the top or bottom edge with the
  /// overlays.
  Widget _slideIn({required bool fromTop, required Widget child}) => IgnorePointer(
        ignoring: !_overlays,
        child: SlideTransition(
          position: Tween(begin: Offset(0, fromTop ? -1 : 1), end: Offset.zero).animate(_overlayCurve),
          child: child,
        ),
      );

  /// Middle tap / click and Enter.
  void _toggleOverlays() {
    if (_overlays) {
      // Python _hide_overlays: not while the scrubber is dragged or a
      // panel is up.
      if (!_scrubDragging && !_panelUp) _setOverlays(false);
    } else {
      _showOverlays();
    }
  }

  /// Python _set_reading_flow: saved for every book.
  void _setRtl(bool rtl) {
    setState(() {
      _rtl = rtl;
      _continuous = false;
    });
    _prefs.setString(kSettingReaderFlow, rtl ? kReaderFlowRtl : kReaderFlowLtr);
  }

  void _setContinuous() {
    setState(() => _continuous = true);
    _prefs.setString(kSettingReaderFlow, kReaderFlowContinuous);
  }

  /// Python R: left to right > right to left > continuous.
  void _cycleFlow() {
    if (_continuous) return _setRtl(false);
    _rtl ? _setContinuous() : _setRtl(true);
  }

  /// The reading flow's icon and name, as the menu and footer show it.
  String get _flowIcon => _continuous ? 'flow_continuous' : (_rtl ? 'flow_rtl' : 'flow_ltr');
  String _flowName(AppLocalizations l) => _continuous ? l.readerContinuous : (_rtl ? l.readerRtl : l.readerLtr);

  /// The footer's buttons (as Chunky's): cycle, and say what it now is.
  void _tapFlow() {
    _cycleFlow();
    _showNote(_flowName(context.l10n));
  }

  void _tapLayout() {
    _setLayout(_layout.nextInCycle);
    _showNote(layoutLabel(context.l10n, _layout));
  }

  /// The flow the pages are shown in: right to left only when paged.
  bool get _flowRtl => _rtl && !_continuous;

  /// The layout the pages are shown in: continuous overrides the display
  /// mode.
  PageLayout get _viewLayout => _continuous ? PageLayout.continuous : _layout;

  /// Python _set_page_layout: saved for every book.
  void _setLayout(PageLayout layout) {
    // Python: choosing a display mode leaves continuous flow.
    if (_continuous) _setRtl(_rtl);
    setState(() => _layout = layout);
    _prefs.setString(kSettingReaderLayout, layout.value);
  }

  /// Python _set_bg_mode.
  void _setBgMode(BackgroundMode mode) {
    setState(() => _bgMode = mode);
    _prefs.setString(kSettingReaderBgMode, mode.value);
  }

  /// Python _set_custom_bg_color: a chosen colour becomes the background;
  /// cancelling changes nothing.
  Future<void> _chooseCustomBg(Map<String, Color> colors) async {
    final c = await showColorPickerDialog(context,
        initial: _bgCustom, colors: colors, title: context.l10n.readerChooseBackground);
    if (c == null || !mounted) return;
    setState(() => _bgCustom = c);
    _prefs.setString(kSettingReaderBgColor, hexColor(c));
    _setBgMode(BackgroundMode.custom);
  }

  /// Python _set_scaling_quality.
  void _setQuality(PageQuality q) {
    setState(() => _quality = q);
    _prefs.setString(kSettingReaderScaling, q.value);
  }

  void _setTapTurn(TapTurn t) {
    setState(() => _tapTurn = t);
    _prefs.setString(kSettingReaderTapTurn, t.value);
  }

  void _setTapZone(double zone) {
    setState(() => _tapZone = zone);
    _prefs.setDouble(kSettingReaderTapZone, zone);
  }

  void _setSwipeTurn(SwipeTurn t) {
    setState(() => _swipeTurn = t);
    _prefs.setString(kSettingReaderSwipeTurn, t.value);
  }

  /// Show Page Number on Turn: as set, else on in TV mode only (there is
  /// no quicker way there to see where you are).
  bool get _pageNumberOnTurn => _prefs.getBool(kSettingReaderPageNumber) ?? _mode == AppMode.tv;

  void _setPageNumberOnTurn(bool on) {
    setState(() {});
    _prefs.setBool(kSettingReaderPageNumber, on);
  }

  /// A turn with the bars hidden: the page number, which fades away a
  /// moment after the last turn.
  void _flashPageNumber() {
    if (!_pageNumberOnTurn || _overlays) return;
    _pageNumberTimer?.cancel();
    _pageNumberTimer = Timer(kPageNumberLinger, () {
      if (mounted) setState(() => _pageNumberShown = false);
    });
    if (!_pageNumberShown) setState(() => _pageNumberShown = true);
  }

  void _setResetZoom(bool on) {
    setState(() => _resetZoom = on);
    _prefs.setBool(kSettingReaderResetZoom, on);
  }

  /// How each input device behaves: Touch mode's page-turn settings apply
  /// to fingers; in Desktop and TV modes the standard ones.
  ReaderBehaviors get _behaviors =>
      !_touchMode ? ReaderBehaviors.standard : touchModeBehaviors(tap: _tapTurn, swipe: _swipeTurn, tapZone: _tapZone);

  /// Python _toggle_deyellow.
  void _toggleDeYellow() => setState(() => _deYellow = !_deYellow);

  void _setFirstPageIsCover(bool cover) {
    setState(() => _firstPageIsCover = cover);
    _prefs.setBool(kSettingReaderFirstPageCover, cover);
  }

  /// O: shifts the two-page pairing by a page, for pages stripped from a
  /// scan (spread_offset_notes.md: "Offset Phase Swapped" / "Offset Reset").
  void _swapOffset() {
    setState(() => _offsetSwapped = !_offsetSwapped);
    _showNote(_offsetSwapped ? context.l10n.readerOffsetSwapped : context.l10n.readerOffsetReset);
  }

  /// Pages paired as the viewport (the whole screen) pairs them.
  SpreadPairing _pairing(PageSource s) {
    final size = MediaQuery.sizeOf(context);
    return pairingFor(
      layout: _viewLayout,
      viewportWidth: size.width,
      viewportHeight: size.height,
      total: s.pageCount,
      firstPageIsCover: _firstPageIsCover,
      offsetSwapped: _offsetSwapped,
    );
  }

  // ---- Cursor (desktop) -----------------------------------------------------------

  void _bumpCursor() {
    if (_touchMode) return;
    if (_cursorHidden) setState(() => _cursorHidden = false);
    _cursorTimer?.cancel();
    _cursorTimer = Timer(kCursorHide, () {
      if (mounted) setState(() => _cursorHidden = true);
    });
  }

  // ---- Help, menu, full screen ------------------------------------------------------

  void _toggleHelp() {
    _showOverlays();
    setState(() => _help = !_help);
    if (!_help) _viewport?.requestFocus();
  }

  void _closeHelp() {
    setState(() => _help = false);
    _viewport?.requestFocus();
  }

  /// Opens the menu under its button, (M key) in the middle of the reader,
  /// or (right-click) at the pointer, [atGlobal].
  void _openMenu({bool centred = false, Offset? atGlobal}) {
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stack == null) return;
    final button = _menuButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final at = atGlobal != null
        ? stack.globalToLocal(atGlobal)
        : !centred && button != null
            ? stack.globalToLocal(button.localToGlobal(Offset(0, button.size.height)))
            : stack.size.center(Offset.zero);
    setState(() {}); // menu entries reflect the current fit and settings
    _menu.open(position: at);
    if (_mode == AppMode.tv) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _menu.isOpen) _menuFirst.requestFocus();
      });
    }
  }

  Future<void> _toggleFullScreen() async {
    if (!_windowed) return;
    final next = !await windowManager.isFullScreen();
    await windowManager.setFullScreen(next);
    if (mounted) setState(() => _fullScreen = next);
  }

  void _onScreenAction(ReaderAction a) {
    switch (a) {
      case ReaderAction.showHelp:
        _toggleHelp();
      case ReaderAction.showMenu:
        _openMenu(centred: true);
      case ReaderAction.toggleFullScreen:
        _toggleFullScreen();
      case ReaderAction.showInfo:
        _toggleInfo();
      case ReaderAction.cycleFlow:
        _cycleFlow();
      case ReaderAction.cycleLayout:
        _setLayout(_layout.nextInCycle);
      case ReaderAction.swapOffset:
        _swapOffset();
      case ReaderAction.bookLeft:
        _jumpBook(false);
      case ReaderAction.bookRight:
        _jumpBook(true);
      default:
        break;
    }
  }

  /// Esc and Back: a panel that is up closes first.
  void _exit() {
    if (_panelUp) {
      _closePanels();
      return;
    }
    // TV: past the system back's steps (_tvBack), which hold the route.
    _mode == AppMode.tv ? Navigator.of(context).pop() : Navigator.of(context).maybePop();
  }

  /// TV: the remote's Back (on Android a system back, not a key) puts away
  /// what is up before it leaves: a panel, then the overlays, then a zoom
  /// (back to fit).
  void _tvBack() {
    final controller = _viewport?.controller;
    if (_panelUp) {
      _closePanels();
    } else if (_overlays) {
      _setOverlays(false);
    } else if (controller != null && controller.zoomed) {
      controller.perform(ReaderAction.back);
    } else {
      Navigator.of(context).pop();
    }
  }

  // ---- Pages and progress -----------------------------------------------------------

  void _onIndexChanged(int i) {
    setState(() {
      _index = i;
      _adjacent = null; // turned back into the book
    });
    _flashPageNumber();
    _saveTimer?.cancel();
    _saveTimer = Timer(kProgressSaveDelay, _saveProgress);
  }

  void _saveProgress() {
    final source = _source;
    if (source == null) return;
    _book.savePosition(_index, source.pageCount);
  }

  /// A short note at the bottom (Python show_toast).
  void _showNote(String note) {
    _noteTimer?.cancel();
    _noteTimer = Timer(kNoteLinger, () {
      if (mounted) setState(() => _note = null);
    });
    setState(() => _note = note);
  }

  // ---- Build -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final colors = ref.watch(themeProvider).colors;
    ref.watch(appModeProvider); // a change of mode rebuilds (bars, cursor)
    final page = Scaffold(
      backgroundColor: colors['reader_page_bg'],
      body: switch ((source, _error)) {
        (_, final Object e) => _Message(
            color: colors['reader_overlay_text_dim']!,
            icon: Icons.error_outline,
            text: e.toString(),
            action: TextButton(onPressed: _exit, child: Text(context.l10n.commonBack)),
          ),
        (null, _) => _Message(color: colors['reader_overlay_text_dim']!, icon: null, text: context.l10n.readerOpening),
        (final PageSource s, _) => _reader(s, colors),
      },
    );
    if (_mode != AppMode.tv) return page;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _tvBack();
      },
      child: page,
    );
  }

  Widget _reader(PageSource s, Map<String, Color> colors) {
    final shown = _scrubPage ?? _index;
    final reader = Stack(
      key: _stackKey,
      children: [
        Positioned.fill(
          // Python: a right-click anywhere opens the reader menu there.
          child: GestureDetector(
            onSecondaryTapUp: (d) {
              _openMenu(atGlobal: d.globalPosition);
            },
            child: ReaderViewport(
              key: _viewportKey,
              source: s,
              index: _index,
              rtl: _flowRtl,
              layout: _viewLayout,
              firstPageIsCover: _firstPageIsCover,
              offsetSwapped: _offsetSwapped,
              onIndexChanged: _onIndexChanged,
              onToggleChrome: _toggleOverlays,
              onBoundary: _onBoundary,
              onReadingAction: _onReadingAction,
              onExit: _exit,
              onScreenAction: _onScreenAction,
              colors: colors,
              backgroundFor: (pages) => ReaderBackground(
                source: s,
                pages: pages,
                mode: _bgMode.inLayout(continuous: _continuous),
                custom: _bgCustom,
                deYellow: _deYellow,
              ),
              quality: _quality,
              deYellow: _deYellow,
              sampleNeighbours: _bgMode.inLayout(continuous: _continuous).sampled,
              tv: _mode == AppMode.tv,
              behaviors: _behaviors,
              resetZoomOnTurn: _resetZoom,
              showZoomLevel: ref.watch(settingsProvider).debugZoomLevel,
            ),
          ),
        ),
        // Built while shown or still sliding out; a sliding-out bar takes
        // no input, so a tap goes to the page.
        if (_pageNumberOnTurn)
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.paddingOf(context).bottom + UIConstants.s(kPageNumberMargin),
            child: Center(
              child: AnimatedOpacity(
                key: const ValueKey('reader-page-number'),
                opacity: _pageNumberShown ? 1 : 0,
                duration: kPageNumberFade,
                child: PositionPill(text: _pairing(s).counter(_index), colors: colors),
              ),
            ),
          ),
        if (_overlays || !_overlaySlide.isDismissed) ...[
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: _slideIn(fromTop: true, child: _tvBar(colors, ReaderHeader(
              key: _headerKey,
              metrics: _metrics,
              colors: colors,
              title: _book.title,
              subtitle: _book.subtitle,
              onBack: _exit,
              onTitleTap: _toggleInfo,
              menuButton: ReaderBarButton(
                key: _menuButtonKey,
                focusNode: _menuFocus,
                metrics: _metrics,
                colors: colors,
                icon: 'menu',
                tooltip: context.l10n.readerSettings,
                onPressed: () {
                  _showOverlays();
                  _openMenu();
                },
              ),
            ))),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _slideIn(fromTop: false, child: _tvBar(colors, ReaderFooter(
              metrics: _metrics,
              colors: colors,
              counter: _pairing(s).counter(shown),
              widestCounter: _pairing(s).widestCounter,
              // TV: the scrubber's Left and Right turn pages, so these
              // couldn't be reached; the menu has both.
              leading: _mode == AppMode.tv
                  ? null
                  : ReaderBarButton(
                      key: const Key('reader-flow-button'),
                      metrics: _metrics,
                      colors: colors,
                      icon: _flowIcon,
                      tooltip: context.l10n.readerReadingFlow,
                      onPressed: _tapFlow,
                    ),
              trailing: _mode == AppMode.tv
                  ? null
                  : ReaderBarButton(
                      key: const Key('reader-layout-button'),
                      metrics: _metrics,
                      colors: colors,
                      icon: kLayoutIcons[_layout]!,
                      tooltip: context.l10n.readerDisplayMode,
                      enabled: !_continuous,
                      onPressed: _tapLayout,
                    ),
              scrubber: _tvScrubber(s, colors, PageScrubber(
                pageCount: s.pageCount,
                index: shown,
                rtl: _flowRtl,
                activeColor: colors['brand_primary']!,
                colors: colors,
                onScrub: (i) {
                  if (i != _scrubPage) HapticFeedback.selectionClick();
                  setState(() => _scrubPage = i);
                },
                onJump: (i) {
                  setState(() => _scrubPage = null);
                  if (i != _index) _onIndexChanged(i);
                },
                onPreview: (r) {
                  final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
                  setState(() => _preview = r == null || stack == null
                      ? null
                      : (page: r.page, anchor: stack.globalToLocal(r.anchor)));
                },
                onDragging: (d) => _scrubDragging = d,
              )),
            ))),
          ),
          if (_preview != null)
            ScrubPreview(
              source: s,
              colors: colors,
              page: _preview!.page,
              anchor: _preview!.anchor,
              readerWidth: MediaQuery.sizeOf(context).width,
            ),
        ],
        // A note: a small pill in the middle, above the bottom bar when it
        // shows (Python's toast), as the page number on a turn is.
        if (_note case final note?)
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.paddingOf(context).bottom +
                UIConstants.s(kPageNumberMargin + (_overlays ? _metrics.footerHeight : 0)),
            child: IgnorePointer(child: Center(child: PositionPill(key: const ValueKey('reader-note'), text: note, colors: colors))),
          ),
        if (_panelUp)
          // Python's popovers close on a click elsewhere.
          Positioned.fill(
            child: GestureDetector(
              key: const ValueKey('reader-panel-barrier'),
              behavior: HitTestBehavior.opaque,
              onTap: _closePanels,
            ),
          ),
        if (_info) _infoPanel(colors),
        if (_adjacent case final a?) _adjacentPanel(a.direction, a.index, colors),
        if (_help)
          Positioned.fill(child: ReaderHelp(colors: colors, fullScreen: _windowed, onClose: _closeHelp)),
      ],
    );

    // The menu hangs off an empty anchor in the top-left corner, opened at
    // a position from there (the reader's own origin). Anchored on the
    // whole reader, every click would count as inside the menu and none
    // would close it. As a Qt popup, the click that closes it does nothing
    // else (no page turn).
    final menu = Stack(children: [
      Positioned.fill(child: reader),
      Positioned(
        left: 0,
        top: 0,
        child: MenuAnchor(
          controller: _menu,
          consumeOutsideTap: true,
          onClose: () => _viewport?.requestFocus(),
          style: _menuStyle(colors),
          menuChildren: _menuEntries(colors),
          child: const SizedBox.shrink(),
        ),
      ),
    ]);

    if (_touchMode) return menu;
    return Listener(
      onPointerDown: (_) => _bumpCursor(),
      onPointerMove: (_) => _bumpCursor(),
      child: MouseRegion(
        onHover: (_) => _bumpCursor(),
        cursor: _cursorHidden ? SystemMouseCursors.none : MouseCursor.defer,
        child: menu,
      ),
    );
  }

  /// The info popup, hanging from the header (Python: centred below it).
  /// Hangs from the header (Python); on a phone it is the browser's quick
  /// details (no cover, the title and subtitle), and on touch screens the
  /// text is a little larger.
  Widget _infoPanel(Map<String, Color> colors) {
    final width = MediaQuery.sizeOf(context).width;
    final header = _infoTop ?? MediaQuery.paddingOf(context).top + UIConstants.s(_metrics.headerHeight);
    return Positioned(
      top: header,
      left: 0,
      right: 0,
      bottom: 0,
      child: Align(
        alignment: Alignment.topCenter,
        child: ReaderBookInfo(
          info: _book.info,
          maxWidth: width,
          colors: colors,
          compact: WindowSizeClass.of(context).isCompact,
          title: _book.title,
          subtitle: _book.subtitle,
        ),
      ),
    );
  }

  /// Python _handle_boundary's placement: beside the page, on the side the
  /// book lies (the next book on the right, mirrored right-to-left).
  Widget _adjacentPanel(int direction, int index, Map<String, Color> colors) {
    final s = UIConstants.s;
    if (_continuous) {
      // Python: centred, the next book at the bottom, the previous at the
      // top, pointing down / up the strip.
      final next = direction > 0;
      return Positioned.fill(
        child: Align(
          alignment: next ? Alignment.bottomCenter : Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: s(kAdjacentEndInset), horizontal: s(kAdjacentSideInset) / 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AdjacentBookCard(
                key: const ValueKey('adjacent-card'),
                book: widget.shelf!.bookAt(index),
                direction: direction,
                arrowSide: next ? 'bottom' : 'top',
                colors: colors,
                onTap: () => _switchTo(index),
              ),
            ),
          ),
        ),
      );
    }
    final right = (direction > 0) != _rtl;
    return Positioned.fill(
      child: Align(
        alignment: right ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: s(kAdjacentSideInset), vertical: s(kAdjacentSideInset) / 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: AdjacentBookCard(
              key: const ValueKey('adjacent-card'),
              book: widget.shelf!.bookAt(index),
              direction: direction,
              arrowSide: right ? 'right' : 'left',
              colors: colors,
              onTap: () => _switchTo(index),
            ),
          ),
        ),
      ),
    );
  }

  /// Python _update_settings_menu, with the entries whose features exist.
  /// The reader menu and its submenus: a thin border, so a submenu over
  /// the menu (on a phone) does not run into it.
  MenuStyle _menuStyle(Map<String, Color> colors) => MenuStyle(
        backgroundColor: WidgetStatePropertyAll(colors['bg_header']),
        side: WidgetStatePropertyAll(BorderSide(color: colors['reader_popup_border']!, width: kReaderMenuBorderWidth)),
      );

  List<Widget> _menuEntries(Map<String, Color> colors) {
    final fg = colors['content_primary']!;
    final size = UIConstants.s(18);
    Widget icon(String name) => AppIcon(name, size: size, color: fg);
    final text = TextStyle(color: fg);
    final fit = _viewport?.controller.fit ?? FitMode.fitPage;
    final check = Icon(Icons.check, size: size, color: fg);
    // TV: the first entry takes the focus as the menu opens.
    final firstFocus = _mode == AppMode.tv ? _menuFirst : null;
    return [
      if (_windowed)
        MenuItemButton(
          focusNode: firstFocus,
          leadingIcon: icon(_fullScreen ? 'minimize' : 'fullscreen'),
          onPressed: _toggleFullScreen,
          child: Text(_fullScreen ? context.l10n.readerExitFullScreen : context.l10n.readerEnterFullScreen, style: text),
        ),
      // Keyboard entries: in Touch mode the header's back button leaves, and
      // the help lists keys (a remote has none of them: TV has no help yet).
      if (!_touchMode)
        MenuItemButton(
            focusNode: _windowed ? null : firstFocus,
            leadingIcon: icon('back'),
            onPressed: _exit,
            child: Text(context.l10n.readerExit, style: text)),
      if (_mode == AppMode.desktop) ...[
        MenuItemButton(leadingIcon: icon('help'), onPressed: _toggleHelp, child: Text(context.l10n.readerShowHelp, style: text)),
      ],
      const Divider(height: 1),
      SubmenuButton(
        leadingIcon: icon(_quality.icon),
        menuStyle: _menuStyle(colors),
        menuChildren: [
          for (final q in PageQuality.values)
            MenuItemButton(
              leadingIcon: icon(q.icon),
              trailingIcon: q == _quality ? check : SizedBox(width: size),
              onPressed: () => _setQuality(q),
              child: Text(qualityLabel(context.l10n, q), style: text),
            ),
        ],
        child: Text(context.l10n.readerPageQuality, style: text),
      ),
      SubmenuButton(
        leadingIcon: icon(kFitIcons[fit]!),
        menuStyle: _menuStyle(colors),
        menuChildren: [
          for (final mode in FitMode.cycle)
            MenuItemButton(
              leadingIcon: icon(kFitIcons[mode]!),
              trailingIcon: mode == fit ? Icon(Icons.check, size: size, color: fg) : SizedBox(width: size),
              onPressed: () => _viewport?.controller.setFit(mode),
              child: Text(fitLabel(context.l10n, mode), style: text),
            ),
          const Divider(height: 1),
          CheckboxMenuButton(
            value: _resetZoom,
            onChanged: (v) => _setResetZoom(v ?? false),
            child: Text(context.l10n.readerResetZoom, style: text),
          ),
        ],
        child: Text(context.l10n.readerPageScaling, style: text),
      ),
      SubmenuButton(
        leadingIcon: icon(kLayoutIcons[_layout]!),
        menuStyle: _menuStyle(colors),
        menuChildren: [
          for (final layout in PageLayout.cycle)
            MenuItemButton(
              leadingIcon: icon(kLayoutIcons[layout]!),
              trailingIcon:
                  layout == _layout && !_continuous ? Icon(Icons.check, size: size, color: fg) : SizedBox(width: size),
              onPressed: () => _setLayout(layout),
              child: Text(layoutLabel(context.l10n, layout), style: text),
            ),
          const Divider(height: 1),
          CheckboxMenuButton(
            value: _firstPageIsCover,
            onChanged: (v) => _setFirstPageIsCover(v ?? true),
            child: Text(context.l10n.readerFirstPageCover, style: text),
          ),
          MenuItemButton(
            leadingIcon: SizedBox(width: size),
            onPressed: _swapOffset,
            child: Text(_offsetSwapped ? context.l10n.readerResetOffset : context.l10n.readerSwapOffset, style: text),
          ),
        ],
        child: Text(context.l10n.readerDisplayMode, style: text),
      ),
      SubmenuButton(
        leadingIcon: icon(_flowIcon),
        menuStyle: _menuStyle(colors),
        menuChildren: [
          for (final (rtl, label) in [(false, context.l10n.readerLtr), (true, context.l10n.readerRtl)])
            MenuItemButton(
              leadingIcon: icon(rtl ? 'flow_rtl' : 'flow_ltr'),
              trailingIcon: rtl == _rtl && !_continuous ? Icon(Icons.check, size: size, color: fg) : SizedBox(width: size),
              onPressed: () => _setRtl(rtl),
              child: Text(label, style: text),
            ),
          MenuItemButton(
            leadingIcon: icon('flow_continuous'),
            trailingIcon: _continuous ? Icon(Icons.check, size: size, color: fg) : SizedBox(width: size),
            onPressed: _setContinuous,
            child: Text(context.l10n.readerContinuous, style: text),
          ),
        ],
        child: Text(context.l10n.readerReadingFlow, style: text),
      ),
      CheckboxMenuButton(
        value: _pageNumberOnTurn,
        onChanged: (v) => _setPageNumberOnTurn(v ?? false),
        child: Text(context.l10n.readerPageNumber, style: text),
      ),
      // Touch mode only (modelled on Chunky; not in Python).
      if (_touchMode) ...[
        SubmenuButton(
          leadingIcon: Icon(Icons.touch_app, size: size, color: fg),
          menuStyle: _menuStyle(colors),
          menuChildren: [
            for (final t in TapTurn.values)
              MenuItemButton(
                trailingIcon: t == _tapTurn ? check : SizedBox(width: size),
                onPressed: () => _setTapTurn(t),
                child: Text(tapTurnLabel(context.l10n, t), style: text),
              ),
          ],
          child: Text(context.l10n.readerTapTurn, style: text),
        ),
        SubmenuButton(
          leadingIcon: Icon(Icons.width_normal, size: size, color: fg),
          menuStyle: _menuStyle(colors),
          menuChildren: [
            for (final zone in kTouchTapZones)
              MenuItemButton(
                trailingIcon: zone == _tapZone ? check : SizedBox(width: size),
                onPressed: () => _setTapZone(zone),
                child: Text(tapZoneLabel(zone), style: text),
              ),
          ],
          child: Text(context.l10n.readerTapZone, style: text),
        ),
        SubmenuButton(
          leadingIcon: Icon(Icons.swipe, size: size, color: fg),
          menuStyle: _menuStyle(colors),
          menuChildren: [
            for (final t in SwipeTurn.values)
              MenuItemButton(
                trailingIcon: t == _swipeTurn ? check : SizedBox(width: size),
                onPressed: () => _setSwipeTurn(t),
                child: Text(swipeTurnLabel(context.l10n, t), style: text),
              ),
          ],
          child: Text(context.l10n.readerSwipeTurn, style: text),
        ),
      ],
      SubmenuButton(
        leadingIcon: icon(kBackgroundIcons[_bgMode]!),
        menuStyle: _menuStyle(colors),
        menuChildren: [
          for (final mode in BackgroundMode.values)
            MenuItemButton(
              leadingIcon: icon(kBackgroundIcons[mode]!),
              trailingIcon: mode == _bgMode ? check : SizedBox(width: size),
              onPressed: mode == BackgroundMode.custom ? () => _chooseCustomBg(colors) : () => _setBgMode(mode),
              child: Text(backgroundLabel(context.l10n, mode), style: text),
            ),
        ],
        child: Text(context.l10n.readerBackground, style: text),
      ),
      const Divider(height: 1),
      SubmenuButton(
        leadingIcon: icon('filter'),
        menuStyle: _menuStyle(colors),
        menuChildren: [
          CheckboxMenuButton(
            value: _deYellow,
            onChanged: (_) => _toggleDeYellow(),
            child: Text(context.l10n.readerDeYellow, style: text),
          ),
        ],
        child: Text(context.l10n.readerImageFilters, style: text),
      ),
    ];
  }
}

class _Message extends StatelessWidget {
  final Color color;
  final IconData? icon;
  final String text;
  final Widget? action;
  const _Message({required this.color, required this.icon, required this.text, this.action});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(UIConstants.s(24)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon == null)
                const CircularProgressIndicator()
              else
                Icon(icon, color: color, size: UIConstants.s(48)),
              SizedBox(height: UIConstants.s(16)),
              Text(text, textAlign: TextAlign.center, style: TextStyle(color: color)),
              if (action != null) ...[SizedBox(height: UIConstants.s(8)), action!],
            ],
          ),
        ),
      ),
    );
  }
}
