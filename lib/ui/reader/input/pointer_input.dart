// Pointer input for the reader: touch, mouse, stylus and trackpad gestures
// and the mouse wheel, translated into ReaderController commands tagged with
// the device they came from. No decisions are made here.
//
// port: ui/base_reader.py (eventFilter: mouse press/move/release, wheel,
//       native gestures)

import 'dart:async';

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/reader/reader_behavior.dart';
import '../reader_controller.dart';

/// One mouse wheel notch on Linux, in scroll pixels (Flutter's GTK
/// embedder); a trackpad's scrolling on X11 comes in uneven steps.
const double kLinuxWheelNotch = 53.0;

/// A trackpad's scroll burst sometimes has a step of exactly one notch;
/// within this time of an uneven step it still belongs to the burst. A
/// real wheel sends nothing uneven in between.
const Duration kSmoothScrollHold = Duration(milliseconds: 100);

/// How far from a whole number of notches still counts as one.
const double _notchTolerance = 0.01;

/// A trackpad's smooth scroll rather than wheel notches: on Linux, a step
/// that is not a whole number of notches. Elsewhere not known yet (false).
bool isSmoothScroll(Offset delta, TargetPlatform platform) {
  if (platform != TargetPlatform.linux || delta == Offset.zero) return false;
  bool notches(double v) {
    final n = v / kLinuxWheelNotch;
    return (n - n.roundToDouble()).abs() < _notchTolerance;
  }

  return !notches(delta.dx) || !notches(delta.dy);
}

/// The reader's device class for a Flutter pointer kind. A stylus behaves
/// as touch.
InputDevice inputDeviceOf(PointerDeviceKind? kind) => switch (kind) {
      PointerDeviceKind.mouse => InputDevice.mouse,
      PointerDeviceKind.trackpad => InputDevice.trackpad,
      _ => InputDevice.touch,
    };

class ReaderPointerInput extends StatefulWidget {
  final ReaderController controller;
  final Widget child;

  /// Reports the mouse position over the reader (zoom anchor for keys).
  final ValueChanged<Offset?>? onHover;

  /// Called when the reader is pressed, so it can take keyboard focus.
  final VoidCallback? onPressed;

  const ReaderPointerInput({super.key, required this.controller, required this.child, this.onHover, this.onPressed});

  @override
  State<ReaderPointerInput> createState() => _ReaderPointerInputState();
}

class _ReaderPointerInputState extends State<ReaderPointerInput> {
  ReaderController get _c => widget.controller;

  Offset? _doubleTapAt;
  InputDevice _doubleTapDevice = InputDevice.touch;

  /// When the last trackpad (smooth) scroll step arrived.
  Duration? _lastSmooth;

  /// Whether [e] is part of a trackpad's scroll: uneven, or a notch-sized
  /// step inside an uneven burst ([kSmoothScrollHold]).
  bool _isSmooth(PointerScrollEvent e) {
    final last = _lastSmooth;
    final smooth = isSmoothScroll(e.scrollDelta, defaultTargetPlatform) ||
        (last != null && e.timeStamp - last < kSmoothScrollHold);
    if (smooth) _lastSmooth = e.timeStamp;
    return smooth;
  }

  /// A click waiting out the device's click guard (Python _click_timer).
  Timer? _clickTimer;

  /// The double-click window opened by the last click, and where it was
  /// (Python: Qt's MouseButtonDblClick; the click guard only delays a
  /// single click).
  Timer? _doubleClickWindow;
  Offset? _lastClickAt;

  @override
  void dispose() {
    _clickTimer?.cancel();
    _doubleClickWindow?.cancel();
    super.dispose();
  }

  /// Devices with their own click guard (mouse, touch) tell single from
  /// double clicks here; the others use the platform double-tap recognizer.
  bool _ownsClicks(InputDevice d) => _c.behaviors.of(d).clickGuard != null;

  void _onTapUp(TapUpDetails d) {
    final device = inputDeviceOf(d.kind);
    final b = _c.behaviors.of(device);
    final guard = b.clickGuard;
    if (guard == null) return _c.tap(d.localPosition, device);
    final at = d.localPosition;
    if (b.sideTapsAtOnce && _c.isSideTap(at, device)) {
      // No double tap on a side: act now, dropping any waiting tap.
      _clickTimer?.cancel();
      _doubleClickWindow?.cancel();
      _lastClickAt = null;
      return _c.tap(at, device);
    }
    // port: _handle_click / MouseButtonDblClick. A slower double click
    // than the guard has already acted as a click, as in Python.
    final last = _lastClickAt;
    if ((_doubleClickWindow?.isActive ?? false) && last != null && (at - last).distance <= b.doubleTapDistance) {
      _doubleClickWindow!.cancel();
      _lastClickAt = null;
      _clickTimer?.cancel();
      _c.doubleTap(at, device);
      return;
    }
    _lastClickAt = at;
    _doubleClickWindow?.cancel();
    _doubleClickWindow = Timer(b.doubleTapWindow, () {});
    _clickTimer = Timer(guard, () => _c.tap(at, device));
  }

  void _onPointerSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (ev) => _onWheel(ev as PointerScrollEvent));
  }

  /// Python wheel handling: Ctrl+wheel zooms under the mouse; a mouse wheel
  /// notch is a smart step. Trackpads arrive as pan/zoom gestures instead,
  /// except on X11, where their scrolling comes as smooth "mouse" scroll:
  /// that pans (Python's basic emulation).
  void _onWheel(PointerScrollEvent e) {
    final delta = e.scrollDelta;
    final dy = delta.dy;
    if (HardwareKeyboard.instance.isControlPressed) {
      if (dy != 0) _c.zoomStep(dy < 0, e.localPosition, inputDeviceOf(e.kind));
    } else if (e.kind == PointerDeviceKind.mouse) {
      if (_isSmooth(e)) {
        _c.scrollPan(delta);
      } else if (dy != 0) {
        _c.wheelStep(dy > 0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (e) => widget.onHover?.call(e.localPosition),
      onExit: (_) => widget.onHover?.call(null),
      child: Listener(
        onPointerSignal: _onPointerSignal,
        onPointerDown: (_) => widget.onPressed?.call(),
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            ScaleGestureRecognizer: GestureRecognizerFactoryWithHandlers<ScaleGestureRecognizer>(
              () => ScaleGestureRecognizer(),
              (r) => r
                ..onStart = ((d) => _c.gestureStart(inputDeviceOf(d.kind), d.localFocalPoint, d.pointerCount))
                ..onUpdate = ((d) => _c.gestureUpdate(d.localFocalPoint, d.scale, d.pointerCount))
                ..onEnd = ((d) => _c.gestureEnd(d.velocity.pixelsPerSecond)),
            ),
            DoubleTapGestureRecognizer: GestureRecognizerFactoryWithHandlers<DoubleTapGestureRecognizer>(
              () => DoubleTapGestureRecognizer(
                supportedDevices: {
                  for (final k in PointerDeviceKind.values)
                    if (!_ownsClicks(inputDeviceOf(k))) k,
                },
              ),
              (r) => r
                ..onDoubleTapDown = ((d) {
                  _doubleTapAt = d.localPosition;
                  _doubleTapDevice = inputDeviceOf(d.kind);
                })
                ..onDoubleTap = (() => _c.doubleTap(_doubleTapAt, _doubleTapDevice)),
            ),
            TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              () => TapGestureRecognizer(),
              (r) => r.onTapUp = _onTapUp,
            ),
          },
          child: widget.child,
        ),
      ),
    );
  }
}
