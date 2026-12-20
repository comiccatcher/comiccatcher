// The facets panel: one row of choices per facet group; picking one opens
// the feed filtered or sorted that way.
//
// port: ui/views/feed_browser.py (_update_facets: a menu with a submenu per
//       group). v2 shows the groups side by side, marks the active choice
//       and shows counts when the server gives them.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/feed/facets.dart';
import '../components/adaptive_panel.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';

/// Wider than view options: facet groups can hold many choices.
const double kFacetsPopoverWidth = 420;

/// Shows [groups]; resolves to the group and option picked, or null.
Future<(FacetGroup, FacetOption)?> showFacets(BuildContext anchorContext, List<FacetGroup> groups) =>
    showAdaptivePanel<(FacetGroup, FacetOption)>(
      anchorContext,
      width: kFacetsPopoverWidth,
      builder: (_) => _FacetsPanel(groups: groups),
    );

class _FacetsPanel extends ConsumerWidget {
  final List<FacetGroup> groups;
  const _FacetsPanel({required this.groups});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(themeProvider).colors;
    final label = TextStyle(color: colors['content_secondary'], fontSize: UIConstants.fontSizeSectionHeader);
    final pad = EdgeInsets.symmetric(horizontal: UIConstants.s(20), vertical: UIConstants.s(6));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: UIConstants.s(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final g in groups) ...[
              Padding(padding: pad, child: Text(g.title, style: label)),
              Padding(
                padding: pad,
                child: Wrap(
                  spacing: UIConstants.s(8),
                  runSpacing: UIConstants.s(6),
                  children: [
                    for (final o in g.options)
                      ChoiceChip(
                        label: Text(o.count == null ? o.title : '${o.title} (${o.count})'),
                        selected: o.active,
                        onSelected: (_) => Navigator.of(context).pop((g, o)),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
