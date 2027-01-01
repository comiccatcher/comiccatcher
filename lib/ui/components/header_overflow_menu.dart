// In the compact (phone) layout a top bar's actions fold into one "more"
// button, leaving its title the width; wider layouts keep separate
// buttons (Python's).

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../style/theme_manager.dart' show getIconData;
import '../style/window_size.dart';
import '../keys/menu_back.dart';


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
  final MenuController _menu = MenuController();

  @override
  Widget build(BuildContext context) => MenuAnchor(
        controller: _menu,
        // The system Back closes it (keys/menu_back.dart).
        onOpen: () => MenuBack.instance.opened(_menu),
        onClose: () => MenuBack.instance.closed(_menu),
        menuChildren: widget.items(() => _button.currentContext ?? context),
        builder: (context, controller, _) => IconButton(
          key: _button,
          tooltip: context.l10n.headerMore,
          icon: Icon(getIconData('menu')),
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        ),
      );
}
