// The reader's clip mode (Chunky's clip): drag to draw a box over the
// page, then drag its middle to move it or its corners and edges to size
// it; Clip or Cancel. Everything outside the box is dimmed. Over the page
// it takes every touch, click and key, so nothing turns or zooms below.

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../components/position_pill.dart';
import '../style/ui_constants.dart';

/// How far from a corner or an edge a press still takes it (each side of
/// it: a finger's width in all).
const double kClipGrab = 22;

/// The smallest box a resize leaves (a drawn box smaller than this is
/// dropped).
const double kClipMinSize = 32;

/// A handle's drawn square.
const double _kHandleSize = 10;

/// The box's outline.
const double _kOutline = 1.5;

/// Room below the buttons (and above the hint), over the safe area.
const double _kMargin = 24;

/// Between the two buttons.
const double _kButtonGap = 16;

/// What a press on the box takes hold of.
enum ClipHandle { move, top, bottom, left, right, topLeft, topRight, bottomLeft, bottomRight }

/// The part of [box] under [p], with [grab] of play round its corners and
/// edges (corners first); null outside it.
ClipHandle? clipHandleAt(Rect box, Offset p, double grab) {
  bool near(double a, double b) => (a - b).abs() <= grab;
  final inX = p.dx >= box.left - grab && p.dx <= box.right + grab;
  final inY = p.dy >= box.top - grab && p.dy <= box.bottom + grab;
  if (!inX || !inY) return null;
  final left = near(p.dx, box.left), right = near(p.dx, box.right);
  final top = near(p.dy, box.top), bottom = near(p.dy, box.bottom);
  if (top && left) return ClipHandle.topLeft;
  if (top && right) return ClipHandle.topRight;
  if (bottom && left) return ClipHandle.bottomLeft;
  if (bottom && right) return ClipHandle.bottomRight;
  if (top) return ClipHandle.top;
  if (bottom) return ClipHandle.bottom;
  if (left) return ClipHandle.left;
  if (right) return ClipHandle.right;
  return box.contains(p) ? ClipHandle.move : null;
}

/// [start] dragged by [delta] at [handle]: moved whole, or its edges moved,
/// within [bounds] and no smaller than [minSize] (an edge stops rather
/// than crossing the other).
Rect clipDragged(Rect start, ClipHandle handle, Offset delta, Rect bounds, double minSize) {
  if (handle == ClipHandle.move) {
    final dx = delta.dx.clamp(bounds.left - start.left, bounds.right - start.right);
    final dy = delta.dy.clamp(bounds.top - start.top, bounds.bottom - start.bottom);
    return start.shift(Offset(dx, dy));
  }
  var Rect(:left, :top, :right, :bottom) = start;
  if (handle case ClipHandle.left || ClipHandle.topLeft || ClipHandle.bottomLeft) {
    left = (left + delta.dx).clamp(bounds.left, right - minSize);
  }
  if (handle case ClipHandle.right || ClipHandle.topRight || ClipHandle.bottomRight) {
    right = (right + delta.dx).clamp(left + minSize, bounds.right);
  }
  if (handle case ClipHandle.top || ClipHandle.topLeft || ClipHandle.topRight) {
    top = (top + delta.dy).clamp(bounds.top, bottom - minSize);
  }
  if (handle case ClipHandle.bottom || ClipHandle.bottomLeft || ClipHandle.bottomRight) {
    bottom = (bottom + delta.dy).clamp(top + minSize, bounds.bottom);
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

/// The box drawn from [from] to [to], kept within [bounds].
Rect clipDrawn(Offset from, Offset to, Rect bounds) {
  Offset inside(Offset p) => Offset(p.dx.clamp(bounds.left, bounds.right), p.dy.clamp(bounds.top, bounds.bottom));
  return Rect.fromPoints(inside(from), inside(to));
}

/// The mouse pointer over [handle] (null: drawing a new box).
MouseCursor _cursorFor(ClipHandle? handle) => switch (handle) {
      null => SystemMouseCursors.precise,
      ClipHandle.move => SystemMouseCursors.move,
      ClipHandle.top || ClipHandle.bottom => SystemMouseCursors.resizeUpDown,
      ClipHandle.left || ClipHandle.right => SystemMouseCursors.resizeLeftRight,
      ClipHandle.topLeft || ClipHandle.bottomRight => SystemMouseCursors.resizeUpLeftDownRight,
      ClipHandle.topRight || ClipHandle.bottomLeft => SystemMouseCursors.resizeUpRightDownLeft,
    };

class ClipOverlay extends StatefulWidget {
  final Map<String, Color> colors;
  final VoidCallback onCancel;

  /// The box, in this overlay's own coordinates (the reader's).
  final ValueChanged<Rect> onClip;

  const ClipOverlay({super.key, required this.colors, required this.onCancel, required this.onClip});

  @override
  State<ClipOverlay> createState() => _ClipOverlayState();
}

class _ClipOverlayState extends State<ClipOverlay> {
  Rect? _box;

  /// The drag under way: what it holds (null: drawing), where it started,
  /// and the box then.
  ({ClipHandle? handle, Offset origin, Rect? start})? _drag;

  MouseCursor _cursor = SystemMouseCursors.precise;

  double get _grab => UIConstants.s(kClipGrab);
  double get _min => UIConstants.s(kClipMinSize);

  ClipHandle? _handleAt(Offset p) => _box == null ? null : clipHandleAt(_box!, p, _grab);

  void _start(Offset p) => _drag = (handle: _handleAt(p), origin: p, start: _box);

  void _update(Offset p, Rect bounds) {
    final drag = _drag;
    if (drag == null) return;
    setState(() => _box = switch ((drag.handle, drag.start)) {
          (final handle?, final start?) => clipDragged(start, handle, p - drag.origin, bounds, _min),
          _ => clipDrawn(drag.origin, p, bounds),
        });
  }

  void _end() {
    final box = _box;
    // A box drawn too small (a tap, a slip) is dropped.
    if (_drag?.handle == null && box != null && (box.width < _min || box.height < _min)) {
      setState(() => _box = null);
    }
    _drag = null;
  }

  void _clip() {
    if (_box case final box?) widget.onClip(box);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        widget.onCancel();
      } else if (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter) {
        _clip();
      }
    }
    // Every key stops here: nothing turns or zooms below.
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final colors = widget.colors;
    final l = context.l10n;
    final padding = MediaQuery.paddingOf(context);
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: LayoutBuilder(builder: (context, constraints) {
        final bounds = Offset.zero & constraints.biggest;
        return Stack(children: [
          Positioned.fill(
            child: MouseRegion(
              cursor: _cursor,
              onHover: (e) {
                final cursor = _cursorFor(_handleAt(e.localPosition));
                if (cursor != _cursor) setState(() => _cursor = cursor);
              },
              child: GestureDetector(
                key: const ValueKey('clip-area'),
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onPanStart: (d) => _start(d.localPosition),
                onPanUpdate: (d) => _update(d.localPosition, bounds),
                onPanEnd: (_) => _end(),
                onPanCancel: _end,
                child: CustomPaint(
                  key: const ValueKey('clip-box'),
                  painter: _ClipPainter(
                    box: _box,
                    dim: colors['reader_overlay_bg']!,
                    line: colors['reader_overlay_text']!,
                    outline: s(_kOutline),
                    handle: s(_kHandleSize),
                  ),
                ),
              ),
            ),
          ),
          if (_box == null)
            Positioned(
              left: 0,
              right: 0,
              top: padding.top + s(_kMargin),
              child: IgnorePointer(child: Center(child: PositionPill(text: l.readerClipHint, colors: colors))),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: padding.bottom + s(_kMargin),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              FilledButton(
                key: const ValueKey('clip-cancel'),
                style: FilledButton.styleFrom(
                  backgroundColor: colors['reader_popup_bg'],
                  foregroundColor: colors['reader_overlay_text'],
                ),
                onPressed: widget.onCancel,
                child: Text(l.commonCancel),
              ),
              SizedBox(width: s(_kButtonGap)),
              FilledButton(
                key: const ValueKey('clip-confirm'),
                onPressed: _box == null ? null : _clip,
                child: Text(l.readerClipConfirm),
              ),
            ]),
          ),
        ]);
      }),
    );
  }
}

/// The dim outside [box] (all of it with none), its outline and handles.
class _ClipPainter extends CustomPainter {
  final Rect? box;
  final Color dim;
  final Color line;
  final double outline;
  final double handle;

  const _ClipPainter({required this.box, required this.dim, required this.line, required this.outline, required this.handle});

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    final box = this.box;
    final shade = Paint()..color = dim;
    if (box == null) {
      canvas.drawRect(all, shade);
      return;
    }
    canvas.drawPath(Path.combine(PathOperation.difference, Path()..addRect(all), Path()..addRect(box)), shade);
    canvas.drawRect(box, Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = outline);
    final fill = Paint()..color = line;
    for (final p in [
      box.topLeft, box.topCenter, box.topRight, box.centerLeft,
      box.centerRight, box.bottomLeft, box.bottomCenter, box.bottomRight,
    ]) {
      canvas.drawRect(Rect.fromCenter(center: p, width: handle, height: handle), fill);
    }
  }

  @override
  bool shouldRepaint(_ClipPainter old) =>
      old.box != box || old.dim != dim || old.line != line || old.outline != outline || old.handle != handle;
}
