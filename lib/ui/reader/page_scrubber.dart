// The reader's page scrubber: a track with a mark per page (segments) and
// a thumb. Pressing jumps to the page under the pointer at once; dragging
// only reports the page under the pointer (the counter follows) and jumps
// on release; hovering with a mouse, or dragging, shows the page preview.
//
// port: ui/base_reader.py (ThumbnailSlider, _on_slider_pressed / _released
//       / _value_changed)

import 'package:material_ui/material_ui.dart';

import '../../core/reader/scrubber.dart';
import '../style/ui_constants.dart';

const double kScrubberTrackHeight = 4;
const double kScrubberThumbRadius = 8;
const double kScrubberMarkRadius = 1.5;

/// Marks are drawn only when pages are at least this far apart.
const double kScrubberMinMarkSpacing = 4;

/// What the preview should show: the page under the pointer and where it
/// is, in global coordinates (the top of the scrubber above that point).
typedef ScrubPreviewRequest = ({int page, Offset anchor});

class PageScrubber extends StatefulWidget {
  final int pageCount;

  /// The page the thumb shows.
  final int index;

  /// Right-to-left books run from the right.
  final bool rtl;
  final Color activeColor;

  /// Theme colours (reader_scrubber_track, reader_overlay_text_dim).
  final Map<String, Color> colors;

  /// While dragging: the page under the pointer (the counter follows).
  final ValueChanged<int> onScrub;

  /// Go to this page (on press, and on release of a drag).
  final ValueChanged<int> onJump;

  /// The preview to show, or null to hide it.
  final ValueChanged<ScrubPreviewRequest?> onPreview;

  /// Dragging started (true) or ended (false); overlays stay up meanwhile.
  final ValueChanged<bool> onDragging;

  const PageScrubber({
    super.key,
    required this.pageCount,
    required this.index,
    required this.onScrub,
    required this.onJump,
    required this.onPreview,
    required this.onDragging,
    required this.activeColor,
    required this.colors,
    this.rtl = false,
  });

  @override
  State<PageScrubber> createState() => _PageScrubberState();
}

class _PageScrubberState extends State<PageScrubber> {
  bool _dragging = false;
  int? _dragPage;

  double get _inset => UIConstants.s(kScrubberThumbRadius);

  /// The page under local [x], over the track between the insets.
  int _pageAt(double x, double width) =>
      scrubberPageAt(x - _inset, width - 2 * _inset, widget.pageCount, inverted: widget.rtl);

  void _preview(Offset local, double width) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    widget.onPreview((page: _pageAt(local.dx, width), anchor: box.localToGlobal(Offset(local.dx, 0))));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth;
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        onHover: (e) => _preview(e.localPosition, width),
        onExit: (_) {
          if (!_dragging) widget.onPreview(null);
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            // A press jumps at once (Python: track click).
            widget.onJump(_pageAt(d.localPosition.dx, width));
            _preview(d.localPosition, width);
          },
          onTapUp: (_) => widget.onPreview(null),
          onHorizontalDragStart: (d) {
            _dragging = true;
            widget.onDragging(true);
            _dragPage = _pageAt(d.localPosition.dx, width);
            widget.onScrub(_dragPage!);
            _preview(d.localPosition, width);
          },
          onHorizontalDragUpdate: (d) {
            final p = _pageAt(d.localPosition.dx, width);
            if (p != _dragPage) widget.onScrub(_dragPage = p);
            _preview(d.localPosition, width);
          },
          onHorizontalDragEnd: (_) => _endDrag(),
          onHorizontalDragCancel: _endDrag,
          child: CustomPaint(
            size: Size(width, box.maxHeight),
            painter: _ScrubberPainter(
              pageCount: widget.pageCount,
              index: widget.index,
              rtl: widget.rtl,
              inset: _inset,
              active: widget.activeColor,
              track: widget.colors['reader_scrubber_track']!,
              read: widget.colors['reader_overlay_text_dim']!,
            ),
          ),
        ),
      );
    });
  }

  void _endDrag() {
    if (!_dragging) return;
    _dragging = false;
    widget.onDragging(false);
    widget.onPreview(null);
    final p = _dragPage;
    _dragPage = null;
    if (p != null) widget.onJump(p);
  }
}

class _ScrubberPainter extends CustomPainter {
  final int pageCount;
  final int index;
  final bool rtl;
  final double inset;
  final Color active;
  final Color track;
  final Color read;

  _ScrubberPainter({
    required this.pageCount,
    required this.index,
    required this.rtl,
    required this.inset,
    required this.active,
    required this.track,
    required this.read,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final w = size.width - 2 * inset;
    double xOf(int i) => inset + scrubberXOf(i, w, pageCount, inverted: rtl);
    final thumbX = xOf(index);
    final startX = rtl ? inset + w : inset;
    final h = UIConstants.s(kScrubberTrackHeight);

    final trackRect = RRect.fromLTRBR(inset, y - h / 2, inset + w, y + h / 2, Radius.circular(h / 2));
    canvas.drawRRect(trackRect, Paint()..color = track);
    final done = Rect.fromLTRB(startX < thumbX ? startX : thumbX, y - h / 2, startX < thumbX ? thumbX : startX, y + h / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(done, Radius.circular(h / 2)), Paint()..color = active);

    // A mark per page (the segments), when they are not too crowded.
    if (pageCount > 1 && w / (pageCount - 1) >= UIConstants.s(kScrubberMinMarkSpacing)) {
      final r = UIConstants.s(kScrubberMarkRadius);
      final readPaint = Paint()..color = read;
      final unread = Paint()..color = active.withValues(alpha: 0.7);
      for (var i = 0; i < pageCount; i++) {
        canvas.drawCircle(Offset(xOf(i), y), r, i <= index ? readPaint : unread);
      }
    }
    canvas.drawCircle(Offset(thumbX, y), UIConstants.s(kScrubberThumbRadius), Paint()..color = active);
  }

  @override
  bool shouldRepaint(_ScrubberPainter old) =>
      old.pageCount != pageCount || old.index != index || old.rtl != rtl || old.inset != inset || old.active != active || old.track != track || old.read != read;
}
