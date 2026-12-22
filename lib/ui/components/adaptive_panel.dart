// A panel of controls opened from a toolbar button: a bottom sheet on
// phones, a popover anchored under the button on wide windows.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../style/ui_constants.dart';
import '../style/window_size.dart';

/// Default width of the wide-layout popover.
const double kPopoverWidth = 340;

/// Gap between the anchor button and the popover, and the popover's minimum
/// distance from the window edge.
const double kPopoverGap = 4;
const double kPopoverEdgeMargin = 8;
const double kPopoverRadius = 10;

const Duration kPopoverFade = Duration(milliseconds: 120);

/// Shows [builder]'s panel for the button whose context is [anchorContext].
/// The panel scrolls if it is taller than the space available.
Future<T?> showAdaptivePanel<T>(
  BuildContext anchorContext, {
  required WidgetBuilder builder,
  double width = kPopoverWidth,
}) {
  final screen = MediaQuery.sizeOf(anchorContext);
  if (WindowSizeClass.forWidth(screen.width).isCompact) {
    return showModalBottomSheet<T>(
      context: anchorContext,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(maxHeight: screen.height * 0.85),
      builder: (context) => SingleChildScrollView(child: builder(context)),
    );
  }

  final box = anchorContext.findRenderObject()! as RenderBox;
  final anchor = box.localToGlobal(Offset.zero) & box.size;
  final w = UIConstants.s(width);
  final margin = UIConstants.s(kPopoverEdgeMargin);
  // Right-align with the button, kept inside the window.
  final left = (anchor.right - w).clamp(margin, math.max(margin, screen.width - w - margin)).toDouble();
  final top = anchor.bottom + UIConstants.s(kPopoverGap);

  return showGeneralDialog<T>(
    context: anchorContext,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(anchorContext).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: kPopoverFade,
    transitionBuilder: (context, animation, _, child) => FadeTransition(opacity: animation, child: child),
    pageBuilder: (context, _, _) => Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: w,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: math.max(0, screen.height - top - margin)),
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(UIConstants.s(kPopoverRadius)),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                padding: EdgeInsets.only(top: UIConstants.s(12)),
                child: builder(context),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
