import 'package:material_ui/material_ui.dart';
import '../style/ui_constants.dart';

/// The border's width, before scaling (Python popover_mixin pen_width).
const double kBubbleBorderWidth = 1.5;

/// A word balloon: a rounded box and its tail, drawn as one outline.
///
/// port: ui/components/popover_mixin.py (paint_bubble)
class BubblePainter extends CustomPainter {
  final Color backgroundColor;
  final Color borderColor;
  final String arrowSide;
  final double arrowPos;

  BubblePainter({
    required this.backgroundColor,
    required this.borderColor,
    this.arrowSide = 'left',
    this.arrowPos = 0.5,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double s = UIConstants.scale(1.0);
    final double radius = 12 * s;
    final double arrowW = 15 * s;
    final double arrowBase = 30 * s;
    final double borderW = kBubbleBorderWidth * s;
    // The tail's base sits this far inside the box, so the two merge into
    // one shape with no border across the tail (Python path.simplified()).
    final double overlap = borderW;

    Rect containerRect;
    if (arrowSide == 'left') {
      containerRect = Rect.fromLTWH(arrowW, 0, size.width - arrowW, size.height);
    } else if (arrowSide == 'right') {
      containerRect = Rect.fromLTWH(0, 0, size.width - arrowW, size.height);
    } else if (arrowSide == 'top') {
      containerRect = Rect.fromLTWH(0, arrowW, size.width, size.height - arrowW);
    } else if (arrowSide == 'bottom') {
      containerRect = Rect.fromLTWH(0, 0, size.width, size.height - arrowW);
    } else {
      containerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    }

    Path path = Path()..addRRect(RRect.fromRectAndRadius(containerRect, Radius.circular(radius)));

    if (arrowSide == 'left') {
      double y = containerRect.top + containerRect.height * arrowPos;
      y = y.clamp(containerRect.top + radius + arrowBase / 2, containerRect.bottom - radius - arrowBase / 2);
      
      final Path tri = Path()
        ..moveTo(containerRect.left + overlap, y - arrowBase / 2)
        ..lineTo(containerRect.left - arrowW, y)
        ..lineTo(containerRect.left + overlap, y + arrowBase / 2)
        ..close();
      path = Path.combine(PathOperation.union, path, tri);
    } else if (arrowSide == 'right') {
      double y = containerRect.top + containerRect.height * arrowPos;
      y = y.clamp(containerRect.top + radius + arrowBase / 2, containerRect.bottom - radius - arrowBase / 2);
      
      final Path tri = Path()
        ..moveTo(containerRect.right - overlap, y - arrowBase / 2)
        ..lineTo(containerRect.right + arrowW, y)
        ..lineTo(containerRect.right - overlap, y + arrowBase / 2)
        ..close();
      path = Path.combine(PathOperation.union, path, tri);
    } else if (arrowSide == 'top' || arrowSide == 'bottom') {
      double x = containerRect.left + containerRect.width * arrowPos;
      x = x.clamp(containerRect.left + radius + arrowBase / 2, containerRect.right - radius - arrowBase / 2);
      final out = arrowSide == 'top' ? -1.0 : 1.0;
      final edge = arrowSide == 'top' ? containerRect.top : containerRect.bottom;
      final tip = edge + out * arrowW;
      final base = edge - out * overlap;
      final Path tri = Path()
        ..moveTo(x - arrowBase / 2, base)
        ..lineTo(x, tip)
        ..lineTo(x + arrowBase / 2, base)
        ..close();
      path = Path.combine(PathOperation.union, path, tri);
    }

    // Shadow
    canvas.drawShadow(path, Colors.black, 16 * s, false);

    // Fill
    final Paint fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Border
    final Paint borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderW
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(BubblePainter oldDelegate) {
    return oldDelegate.backgroundColor != backgroundColor ||
           oldDelegate.borderColor != borderColor ||
           oldDelegate.arrowSide != arrowSide ||
           oldDelegate.arrowPos != arrowPos;
  }
}
