// Windows' trackpad pinch: its "pan" includes the zoom's own movement.
//
// Flutter's Windows embedder takes pan straight from DirectManipulation's
// transform (direct_manipulation.cc ConvertToGestureData), which for a
// zoom about the pointer is centre × (1 − scale), with no finger movement
// at all. The reader zooms about the fingers itself, so that part is taken
// back out, or the page slides away during a pinch. Measured on a
// Precision trackpad (Windows 11): every update fitted pan = c(1 − s) for
// one centre c.

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/gestures.dart';

/// [pan] without the zoom's movement about [centre] (in the same global,
/// logical coordinates as the event's position).
Offset pinchPanWithoutZoom(Offset pan, Offset centre, double scale) => pan - centre * (1 - scale);

/// Fingers on the page that make a pinch.
const int kPinchTouches = 2;

/// The reader's scale recogniser: a two-finger touch is a pinch at once
/// (see [handleEvent]); on Windows its trackpad updates are
/// corrected by [pinchPanWithoutZoom] before the recogniser sees them, so
/// the focal point and the end velocity are both right.
class ReaderScaleGestureRecognizer extends ScaleGestureRecognizer {
  /// The last corrected pan per pointer, for the corrected deltas.
  final Map<int, Offset> _lastPan = {};

  /// The touches down in this gesture.
  final Set<int> _touches = {};

  /// Touch: two fingers on the page are a pinch (or a two-finger pan), so
  /// the gesture is claimed as the second lands, not after Flutter's slop.
  /// Waiting left the page still at first, then leapt by the spread made
  /// meanwhile (the scale is measured from where the fingers landed).
  @override
  void handleEvent(PointerEvent event) {
    if (event.kind == PointerDeviceKind.touch) {
      if (event is PointerDownEvent) _touches.add(event.pointer);
      if (event is PointerUpEvent || event is PointerCancelEvent) _touches.remove(event.pointer);
    }
    _handleEvent(event);
    if (event is PointerDownEvent && _touches.length >= kPinchTouches) resolve(GestureDisposition.accepted);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _touches.clear();
    super.didStopTrackingLastPointer(pointer);
  }

  void _handleEvent(PointerEvent event) {
    if (defaultTargetPlatform != TargetPlatform.windows) return super.handleEvent(event);
    if (event is PointerPanZoomStartEvent || event is PointerPanZoomEndEvent) _lastPan.remove(event.pointer);
    if (event is! PointerPanZoomUpdateEvent) return super.handleEvent(event);
    final pan = pinchPanWithoutZoom(event.pan, event.position, event.scale);
    final last = _lastPan[event.pointer] ?? Offset.zero;
    _lastPan[event.pointer] = pan;
    super.handleEvent(PointerPanZoomUpdateEvent(
      viewId: event.viewId,
      timeStamp: event.timeStamp,
      device: event.device,
      pointer: event.pointer,
      position: event.position,
      embedderId: event.embedderId,
      pan: pan,
      panDelta: pan - last,
      scale: event.scale,
      rotation: event.rotation,
      synthesized: event.synthesized,
    ).transformed(event.transform));
  }
}
