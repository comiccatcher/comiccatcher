// The facets panel: a line per facet group, opening its choices; picking
// one opens the feed filtered or sorted that way.
//
// port: ui/views/feed_browser.py (_update_facets: a menu with a submenu per
//       group). v2 marks the active choice and shows counts when the
//       server gives them.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/feed/facets.dart';
import '../components/adaptive_panel.dart';
import '../../core/platform/app_mode.dart';
import '../../data/providers.dart';
import '../../l10n/l10n.dart';
import '../components/settings_panel.dart';
import '../style/theme_manager.dart';

/// Wider than view options: facet groups can hold many choices.
const double kFacetsPopoverWidth = 420;

/// Shows [groups]; resolves to the group and option picked, or null.
Future<(FacetGroup, FacetOption)?> showFacets(BuildContext anchorContext, List<FacetGroup> groups) =>
    showAdaptivePanel<(FacetGroup, FacetOption)>(
      anchorContext,
      width: kFacetsPopoverWidth,
      builder: (_) => _FacetsPanel(groups: groups),
    );

/// A settings panel, as the view options: a line per facet group with its
/// active choice, opening the group's page (its choices, with counts when
/// the server gives them); a pick opens the feed that way. One group:
/// straight to its page. No icons: the server names them, sometimes with
/// its own.
class _FacetsPanel extends ConsumerStatefulWidget {
  final List<FacetGroup> groups;
  const _FacetsPanel({required this.groups});

  @override
  ConsumerState<_FacetsPanel> createState() => _FacetsPanelState();
}

class _FacetsPanelState extends ConsumerState<_FacetsPanel> {
  bool get _single => widget.groups.length == 1;

  /// The open group's page (null: the list).
  late String? _page = _single ? _id(0) : null;

  static String _id(int group) => 'facet-$group';

  void _back() => _single ? Navigator.of(context).pop() : setState(() => _page = null);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back: from a group's page to the list first.
      canPop: _single || _page == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: SettingsPanel(
        colors: ref.watch(themeProvider).colors,
        title: context.l10n.browserFilterSort,
        icon: null,
        page: _page,
        canGoBack: !_single,
        sheet: null,
        tv: ref.watch(appModeProvider) == AppMode.tv,
        onOpen: (id) => setState(() => _page = id),
        onBack: _back,
        onClose: () => Navigator.of(context).pop(),
        groups: [
          SettingsGroup('', [
            for (final (i, g) in widget.groups.indexed)
              ChoiceSetting(
                id: _id(i),
                label: g.title,
                options: [
                  for (final o in g.options)
                    SettingOption(
                      label: o.title,
                      detail: o.count?.toString(),
                      selected: o.active,
                      onSelected: () => Navigator.of(context).pop((g, o)),
                    ),
                ],
              ),
          ]),
        ],
      ),
    );
  }
}
