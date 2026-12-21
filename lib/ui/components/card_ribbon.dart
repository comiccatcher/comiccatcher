// The one horizontal card ribbon, used by the feed browser, the library and
// the detail pages, as Python uses BaseCardRibbon everywhere.
//
// Sizing: the card height, then a gutter, then a slim always-visible
// scrollbar (Python update_ribbon_height, _apply_scrollbar_style).
//
// Mouse: a left-button drag pans the ribbon once it has moved the drag
// start distance; a drag never clicks a card; on release a fast enough drag
// coasts with friction (Python mousePressEvent / mouseMoveEvent /
// mouseReleaseEvent / _on_inertia_tick). The vertical wheel scrolls the
// page, not the ribbon (Python wheelEvent ignores it).
//
// Touch, stylus and trackpad use Flutter's own scrolling, which is what
// those devices expect (Python has no touch support to port).
//
// port: ui/components/base_ribbon.py (BaseCardRibbon)

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import 'comic_card.dart';

/// Qt's default QApplication.startDragDistance: a press becomes a drag once
/// it has moved this far (logical px, not UI-scaled, as in Qt).
const double kRibbonDragStartDistance = 10;

/// Python: velocity = velocity * 0.7 + instant * 0.3 on each drag move.
const double kRibbonVelocityKeep = 0.7;

/// Python: coast only when the release speed is over 100 px/s.
const double kRibbonCoastMinSpeed = 100;

/// Python: coasting stops below 10 px/s.
const double kRibbonCoastStopSpeed = 10;

/// Python: velocity *= 0.92 every 16 ms tick.
const double kRibbonCoastFriction = 0.92;
const Duration kRibbonCoastTick = Duration(milliseconds: 16);

/// A horizontal ribbon of cards.
class CardRibbon extends ConsumerStatefulWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// The cards' height; by default the library card's for the current
  /// size and label settings.
  final double? cardHeight;

  /// A fixed slot width that already includes the space between cards
  /// (feed cards). Without it, cards are spaced by UIConstants.cardSpacing.
  final double? itemExtent;

  /// Space before the first and after the last card.
  final EdgeInsets? padding;

  const CardRibbon({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.cardHeight,
    this.itemExtent,
    this.padding,
  });

  @override
  ConsumerState<CardRibbon> createState() => _CardRibbonState();
}

class _CardRibbonState extends ConsumerState<CardRibbon> with SingleTickerProviderStateMixin {
  final ScrollController _controller = ScrollController();
  late final Ticker _coast;

  // Mouse pan state (Python _is_dragging, _drag_start_scroll, _velocity).
  bool _dragging = false;
  double _dragStartScroll = 0;
  double _lastX = 0;
  Duration? _lastTime;
  double _velocity = 0;
  Duration _lastCoastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _coast = createTicker(_onCoastTick);
  }

  @override
  void dispose() {
    _coast.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _scrollTo(double offset) {
    if (!_controller.hasClients) return;
    final p = _controller.position;
    _controller.jumpTo(offset.clamp(p.minScrollExtent, p.maxScrollExtent));
  }

  void _onPress() {
    _coast.stop();
    _velocity = 0;
  }

  void _onDragStart(double x, Duration time) {
    setState(() => _dragging = true);
    _dragStartScroll = _controller.hasClients ? _controller.offset : 0;
    _lastX = x;
    _lastTime = time;
  }

  /// [dx] is the pointer's travel since the press.
  void _onDragUpdate(double dx, double x, Duration time) {
    final last = _lastTime;
    if (last != null && time > last) {
      final seconds = (time - last).inMicroseconds / Duration.microsecondsPerSecond;
      final instant = (_lastX - x) / seconds;
      _velocity = _velocity * kRibbonVelocityKeep + instant * (1 - kRibbonVelocityKeep);
    }
    _lastX = x;
    _lastTime = time;
    _scrollTo(_dragStartScroll - dx);
  }

  void _onDragEnd() {
    setState(() => _dragging = false);
    _lastTime = null;
    if (_velocity.abs() > kRibbonCoastMinSpeed) {
      _lastCoastTick = Duration.zero;
      _coast.start();
    }
  }

  /// Python _on_inertia_tick, by elapsed time rather than fixed ticks.
  void _onCoastTick(Duration elapsed) {
    if (_velocity.abs() < kRibbonCoastStopSpeed || !_controller.hasClients) {
      _coast.stop();
      return;
    }
    final dt = elapsed - _lastCoastTick;
    _lastCoastTick = elapsed;
    final seconds = dt.inMicroseconds / Duration.microsecondsPerSecond;
    _scrollTo(_controller.offset + _velocity * seconds);
    _velocity *= math.pow(kRibbonCoastFriction, dt.inMicroseconds / kRibbonCoastTick.inMicroseconds);
    final p = _controller.position;
    if (_controller.offset <= p.minScrollExtent || _controller.offset >= p.maxScrollExtent) _coast.stop();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final colors = ref.watch(themeProvider).colors;
    final cardHeight = widget.cardHeight ?? ComicCard.getCardHeight(settings.cardSize, settings.showLabels);
    final gutter = UIConstants.ribbonScrollbarGutter;
    final bar = UIConstants.ribbonScrollbarHeight;
    final padding = widget.padding ?? EdgeInsets.symmetric(horizontal: UIConstants.s(2));

    final Widget list = widget.itemExtent != null
        ? ListView.builder(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: padding,
            itemExtent: widget.itemExtent,
            itemCount: widget.itemCount,
            itemBuilder: widget.itemBuilder,
          )
        : ListView.separated(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: padding,
            itemCount: widget.itemCount,
            separatorBuilder: (context, index) => SizedBox(width: UIConstants.cardSpacing),
            itemBuilder: widget.itemBuilder,
          );

    return SizedBox(
      // Python: card + gutter + scrollbar.
      height: cardHeight + gutter + bar,
      child: ScrollbarTheme(
        data: ScrollbarThemeData(
          thickness: WidgetStatePropertyAll(bar),
          radius: Radius.circular(bar / 2),
          minThumbLength: bar * 4,
          crossAxisMargin: 0,
          mainAxisMargin: 0,
          thumbColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.hovered) || states.contains(WidgetState.dragged)
                  ? colors['content_secondary']
                  : colors['layout_divider']),
        ),
        child: Scrollbar(
          controller: _controller,
          thumbVisibility: true,
          interactive: true,
          child: Padding(
            padding: EdgeInsets.only(bottom: gutter + bar),
            child: MouseRegion(
              cursor: _dragging ? SystemMouseCursors.grabbing : MouseCursor.defer,
              child: RawGestureDetector(
                gestures: {
                  _RibbonMouseDrag: GestureRecognizerFactoryWithHandlers<_RibbonMouseDrag>(
                    () => _RibbonMouseDrag(debugOwner: this),
                    (r) => r
                      ..onPress = _onPress
                      ..onStart = _onDragStart
                      ..onUpdate = _onDragUpdate
                      ..onEnd = _onDragEnd,
                  ),
                },
                child: ScrollConfiguration(
                  behavior: const _RibbonScrollBehavior(),
                  child: list,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The ribbon's own scrollbar is drawn above; the mouse drags through
/// _RibbonMouseDrag, so Flutter's drag scrolling serves the other devices.
class _RibbonScrollBehavior extends MaterialScrollBehavior {
  const _RibbonScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.unknown,
      };

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) => child;
}

/// A left-button mouse drag, recognised once it has moved
/// kRibbonDragStartDistance horizontally. Winning the gesture arena then
/// keeps the card under the pointer from seeing a click; a press released
/// before that is left to the card as a click.
class _RibbonMouseDrag extends OneSequenceGestureRecognizer {
  _RibbonMouseDrag({super.debugOwner}) : super(supportedDevices: {PointerDeviceKind.mouse});

  VoidCallback? onPress;
  void Function(double x, Duration time)? onStart;
  void Function(double dx, double x, Duration time)? onUpdate;
  VoidCallback? onEnd;

  double _startX = 0;
  bool _accepted = false;

  @override
  bool isPointerAllowed(PointerDownEvent event) => event.buttons == kPrimaryButton && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    startTrackingPointer(event.pointer, event.transform);
    _startX = event.position.dx;
    _accepted = false;
    onPress?.call();
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      final dx = event.position.dx - _startX;
      if (!_accepted && dx.abs() > kRibbonDragStartDistance) {
        _accepted = true;
        resolve(GestureDisposition.accepted);
        onStart?.call(event.position.dx, event.timeStamp);
      }
      if (_accepted) onUpdate?.call(dx, event.position.dx, event.timeStamp);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (_accepted) {
        onEnd?.call();
      } else {
        resolve(GestureDisposition.rejected);
      }
      _accepted = false;
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void rejectGesture(int pointer) {
    if (_accepted) onEnd?.call();
    _accepted = false;
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'ribbon mouse drag';
}
