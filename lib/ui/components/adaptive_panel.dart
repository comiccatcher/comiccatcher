// A panel of controls opened from a toolbar button: a bottom sheet on
// phones, a popover anchored under the button on wide windows.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/app_mode.dart';
import '../../data/providers.dart';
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
/// The panel scrolls if it is taller than the space available. In TV mode
/// its first control takes the D-pad as it opens.
Future<T?> showAdaptivePanel<T>(
  BuildContext anchorContext, {
  required WidgetBuilder builder,
  double width = kPopoverWidth,
}) {
  if (ProviderScope.containerOf(anchorContext, listen: false).read(appModeProvider) == AppMode.tv) {
    final panel = builder;
    builder = (context) => _FirstFocus(child: panel(context));
  }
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

/// Focuses the first control of the panel it is in, once shown, unless
/// one already has focus.
class _FirstFocus extends StatefulWidget {
  final Widget child;
  const _FirstFocus({required this.child});

  @override
  State<_FirstFocus> createState() => _FirstFocusState();
}

class _FirstFocusState extends State<_FirstFocus> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scope = FocusScope.of(context);
      if (scope.focusedChild == null) scope.nextFocus();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
