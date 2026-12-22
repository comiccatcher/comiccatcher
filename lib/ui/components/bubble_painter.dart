import 'package:flutter/material.dart';
import '../style/ui_constants.dart';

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

    final Path path = Path()..addRRect(RRect.fromRectAndRadius(containerRect, Radius.circular(radius)));

    if (arrowSide == 'left') {
      double y = containerRect.top + containerRect.height * arrowPos;
      y = y.clamp(containerRect.top + radius + arrowBase / 2, containerRect.bottom - radius - arrowBase / 2);
      
      final Path tri = Path()
        ..moveTo(containerRect.left, y - arrowBase / 2)
        ..lineTo(containerRect.left - arrowW, y)
        ..lineTo(containerRect.left, y + arrowBase / 2)
        ..close();
      path.addPath(tri, Offset.zero);
    } else if (arrowSide == 'right') {
      double y = containerRect.top + containerRect.height * arrowPos;
      y = y.clamp(containerRect.top + radius + arrowBase / 2, containerRect.bottom - radius - arrowBase / 2);
      
      final Path tri = Path()
        ..moveTo(containerRect.right, y - arrowBase / 2)
        ..lineTo(containerRect.right + arrowW, y)
        ..lineTo(containerRect.right, y + arrowBase / 2)
        ..close();
      path.addPath(tri, Offset.zero);
    } else if (arrowSide == 'top' || arrowSide == 'bottom') {
      double x = containerRect.left + containerRect.width * arrowPos;
      x = x.clamp(containerRect.left + radius + arrowBase / 2, containerRect.right - radius - arrowBase / 2);
      final edge = arrowSide == 'top' ? containerRect.top : containerRect.bottom;
      final tip = arrowSide == 'top' ? edge - arrowW : edge + arrowW;
      final Path tri = Path()
        ..moveTo(x - arrowBase / 2, edge)
        ..lineTo(x, tip)
        ..lineTo(x + arrowBase / 2, edge)
        ..close();
      path.addPath(tri, Offset.zero);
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
      ..strokeWidth = 1.5 * s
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
