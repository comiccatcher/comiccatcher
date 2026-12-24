// H / Ctrl+H: help for the view on screen. Each view declares its help by
// wrapping itself in a ViewHelp; the help shown is that of the innermost
// one on screen (its tab showing, its page the top one), followed by the
// keys that work everywhere. The same view gets Esc (onBack) and F5
// (onRefresh), as Python routes them to the view on screen.
//
// port: ui/view_helpers.py (toggle_help_popover, get_help_popover_title,
//       get_help_popover_sections, get_common_help_sections) and each
//       view's get_help_popover_*; ui/app_layout.py (H / Ctrl+H; Esc:
//       _on_header_back_clicked; F5: on_manual_refresh)
//
// Only keys this app handles are listed: a view's own keys are added to
// its ViewHelp as they are implemented.

import 'package:flutter/widgets.dart';

import '../components/help_popover.dart';

/// Python's title when a view names none.
const String kDefaultHelpTitle = 'Controls';

/// Python get_common_help_sections, limited to the keys handled here.
/// [windowed]: full screen and quit are desktop-window keys.
List<HelpSection> commonHelpSections({required bool windowed}) => [
      (
        'GLOBAL NAVIGATION',
        [
          ('Ctrl + F', 'Jump to Catalogs list'),
          ('Ctrl + L', 'Jump to Library'),
          ('Ctrl + +/-', 'Adjust UI scaling'),
          ('Ctrl + 0', 'Reset UI scaling'),
          if (windowed) ('F11 / F', 'Toggle fullscreen'),
          ('F5', 'Refresh the current view'),
          if (windowed) ('Ctrl + Q', 'Quit application'),
        ],
      ),
      (
        'HELP',
        [('H / Ctrl + H', 'Toggle this help popover')],
      ),
    ];

/// A view's help: its title and its own sections (shown before the
/// common ones); and what Esc and F5 do there (nothing when null).
class ViewHelp extends StatefulWidget {
  final String title;
  final List<HelpSection> sections;

  /// Esc: back (Python _on_header_back_clicked).
  final VoidCallback? onBack;

  /// F5: reload what the view shows (Python on_manual_refresh).
  final VoidCallback? onRefresh;

  final Widget child;

  const ViewHelp({
    super.key,
    required this.title,
    this.sections = const [],
    this.onBack,
    this.onRefresh,
    required this.child,
  });

  /// The help of the innermost view on screen, or null when none is.
  static ViewHelp? current() {
    _ViewHelpState? best;
    for (final v in _ViewHelpState._live) {
      if (!v._onScreen) continue;
      if (best == null || (v.context as Element).depth > (best.context as Element).depth) best = v;
    }
    return best?.widget;
  }

  @override
  State<ViewHelp> createState() => _ViewHelpState();
}

class _ViewHelpState extends State<ViewHelp> {
  static final Set<_ViewHelpState> _live = {};

  @override
  void initState() {
    super.initState();
    _live.add(this);
  }

  @override
  void dispose() {
    _live.remove(this);
    super.dispose();
  }

  /// Showing: not in a hidden tab (IndexedStack marks those invisible),
  /// and on the top page of its navigator, and of each navigator around
  /// that one (a tab's pages lie inside the app's).
  bool get _onScreen {
    if (!mounted || !Visibility.of(context)) return false;
    BuildContext? at = context;
    while (at != null) {
      final route = ModalRoute.of(at);
      if (route == null) return true;
      if (!route.isCurrent) return false;
      at = route.navigator?.context;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
