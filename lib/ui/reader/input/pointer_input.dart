// Pointer input for the reader: touch, mouse, stylus and trackpad gestures
// and the mouse wheel, translated into ReaderController commands tagged with
// the device they came from. No decisions are made here.
//
// port: ui/base_reader.py (eventFilter: mouse press/move/release, wheel,
//       native gestures)

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/reader/reader_behavior.dart';
import '../reader_controller.dart';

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
  /// notch is a smart step. Trackpads arrive as pan/zoom gestures instead.
  void _onWheel(PointerScrollEvent e) {
    final dy = e.scrollDelta.dy;
    if (dy == 0) return;
    if (HardwareKeyboard.instance.isControlPressed) {
      _c.zoomStep(dy < 0, e.localPosition, inputDeviceOf(e.kind));
    } else if (e.kind == PointerDeviceKind.mouse) {
      _c.wheelStep(dy > 0);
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
