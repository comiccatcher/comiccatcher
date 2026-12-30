// Changing card size by gesture: two-finger pinch on touch screens,
// trackpad pinch, and Ctrl + mouse wheel on desktop.
//
// Spec §6 touch table: "pinch on the grid to change card size" (Python:
// the Z key cycles sizes). Pointers are watched raw (Listener) rather than
// through a gesture recognizer, so a pinch never competes with scrolling.

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Spread (or squeeze) needed for one size step, as a ratio of the
/// finger distance (or trackpad scale) when the step began.
const double kPinchStepRatio = 1.25;

class CardSizeGestures extends StatefulWidget {
  final Widget child;

  /// +1 for bigger cards, -1 for smaller.
  final ValueChanged<int> onStep;

  const CardSizeGestures({super.key, required this.child, required this.onStep});

  @override
  State<CardSizeGestures> createState() => _CardSizeGesturesState();
}

class _CardSizeGesturesState extends State<CardSizeGestures> {
  final Map<int, Offset> _touches = {};
  double? _baseSpan;
  double _baseScale = 1;

  double? _span() {
    if (_touches.length != 2) return null;
    final p = _touches.values.toList();
    return (p[0] - p[1]).distance;
  }

  /// Steps when [ratio] crosses the threshold; returns true if it stepped
  /// (the caller then re-bases, so one gesture can step more than once).
  bool _check(double ratio) {
    if (ratio >= kPinchStepRatio) {
      widget.onStep(1);
      return true;
    }
    if (ratio <= 1 / kPinchStepRatio) {
      widget.onStep(-1);
      return true;
    }
    return false;
  }

  void _down(PointerDownEvent e) {
    if (e.kind != PointerDeviceKind.touch) return;
    _touches[e.pointer] = e.position;
    _baseSpan = _span();
  }

  void _move(PointerMoveEvent e) {
    if (!_touches.containsKey(e.pointer)) return;
    _touches[e.pointer] = e.position;
    final span = _span();
    final base = _baseSpan;
    if (span == null || base == null || base == 0) return;
    if (_check(span / base)) _baseSpan = span;
  }

  void _up(PointerEvent e) {
    _touches.remove(e.pointer);
    _baseSpan = _span();
  }

  void _panZoomStart(PointerPanZoomStartEvent e) => _baseScale = 1;

  void _panZoomUpdate(PointerPanZoomUpdateEvent e) {
    if (_baseScale == 0) return;
    if (_check(e.scale / _baseScale)) _baseScale = e.scale;
  }

  void _signal(PointerSignalEvent e) {
    if (e is PointerScaleEvent) {
      // Trackpad pinch on platforms that report it as discrete scale events.
      GestureBinding.instance.pointerSignalResolver.register(e, (_) => _check(e.scale));
    } else if (e is PointerScrollEvent && HardwareKeyboard.instance.isControlPressed) {
      // Claim the event so the grid does not scroll as well.
      GestureBinding.instance.pointerSignalResolver.register(e, (_) {
        final dy = e.scrollDelta.dy;
        if (dy != 0) widget.onStep(dy < 0 ? 1 : -1);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    onPointerPanZoomStart: _panZoomStart,
    onPointerPanZoomUpdate: _panZoomUpdate,
    onPointerSignal: _signal,
    child: widget.child,
  );
}

/// Scroll physics for a grid inside [CardSizeGestures]: while Ctrl is held
/// the grid declines wheel scrolling, leaving Ctrl + wheel to resize cards.
/// (Scrollables sit deeper in the hit-test path, so they would otherwise
/// claim the wheel event first.)
class CardSizeScrollPhysics extends AlwaysScrollableScrollPhysics {
  const CardSizeScrollPhysics({super.parent});

  @override
  CardSizeScrollPhysics applyTo(ScrollPhysics? ancestor) => CardSizeScrollPhysics(parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      !HardwareKeyboard.instance.isControlPressed && super.shouldAcceptUserOffset(position);
}
