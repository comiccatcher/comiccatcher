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

/// The reader's scale recogniser; on Windows its trackpad updates are
/// corrected by [pinchPanWithoutZoom] before the recogniser sees them, so
/// the focal point and the end velocity are both right.
class ReaderScaleGestureRecognizer extends ScaleGestureRecognizer {
  /// The last corrected pan per pointer, for the corrected deltas.
  final Map<int, Offset> _lastPan = {};

  @override
  void handleEvent(PointerEvent event) {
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
