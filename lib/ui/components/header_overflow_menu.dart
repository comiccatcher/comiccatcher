// In the compact (phone) layout a top bar's actions fold into one "more"
// button, leaving its title the width; wider layouts keep separate
// buttons (Python's).

import 'package:flutter/material.dart';

import '../style/theme_manager.dart' show getIconData;
import '../style/window_size.dart';

const String kHeaderMoreTooltip = 'More';

/// Whether a top bar folds its actions into [HeaderOverflowMenu].
bool foldHeaderActions(BuildContext context) => WindowSizeClass.of(context).isCompact;

/// The "more" button and its menu. [items] builds the entries; [anchor]
/// gives the button's context, for a panel opened from an entry.
class HeaderOverflowMenu extends StatefulWidget {
  final List<Widget> Function(BuildContext Function() anchor) items;
  const HeaderOverflowMenu({super.key, required this.items});

  @override
  State<HeaderOverflowMenu> createState() => _HeaderOverflowMenuState();
}

class _HeaderOverflowMenuState extends State<HeaderOverflowMenu> {
  final GlobalKey _button = GlobalKey(debugLabel: 'header more');

  @override
  Widget build(BuildContext context) => MenuAnchor(
        menuChildren: widget.items(() => _button.currentContext ?? context),
        builder: (context, controller, _) => IconButton(
          key: _button,
          tooltip: kHeaderMoreTooltip,
          icon: Icon(getIconData('menu')),
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        ),
      );
}
