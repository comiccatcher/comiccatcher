// Browser view options: card size, labels, expand/collapse all sections.
//
// port: ui/views/base_browser.py (cycle_card_size, _toggle_labels),
//       ui/views/feed_browser.py (expand_all, collapse_all, toggle_labels)
// Phones get a bottom sheet; wide windows get a popover anchored under the
// button that opened it (what mouse users expect). Same controls in both.
// Keyboard shortcuts and the header context menu come with step 8.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../components/adaptive_panel.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';

/// Card sizes in cycle order (Python `cycle_card_size`).
const List<String> kCardSizes = [kCardSizeSmall, kCardSizeMedium, kCardSizeLarge];

/// Shows the view options for the browser. [anchorContext] is the context
/// of the button that opened them.
Future<void> showViewOptions(
  BuildContext anchorContext, {
  VoidCallback? onExpandAll,
  VoidCallback? onCollapseAll,
}) =>
    showAdaptivePanel<void>(
      anchorContext,
      builder: (_) => _ViewOptions(onExpandAll: onExpandAll, onCollapseAll: onCollapseAll),
    );

class _ViewOptions extends ConsumerWidget {
  final VoidCallback? onExpandAll;
  final VoidCallback? onCollapseAll;
  const _ViewOptions({this.onExpandAll, this.onCollapseAll});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final colors = ref.watch(themeProvider).colors;
    final label = TextStyle(color: colors['content_secondary'], fontSize: UIConstants.fontSizeSectionHeader);
    final pad = EdgeInsets.symmetric(horizontal: UIConstants.s(20), vertical: UIConstants.s(8));
    final size = kCardSizes.contains(settings.cardSize) ? settings.cardSize : kCardSizeMedium;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: UIConstants.s(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: pad, child: Text('Card size', style: label)),
            Padding(
              padding: pad,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: kCardSizeSmall, label: Text('Small')),
                  ButtonSegment(value: kCardSizeMedium, label: Text('Medium')),
                  ButtonSegment(value: kCardSizeLarge, label: Text('Large')),
                ],
                selected: {size},
                onSelectionChanged: (s) => notifier.setCardSize(s.first),
              ),
            ),
            SwitchListTile(
              contentPadding: pad,
              title: const Text('Show labels'),
              value: settings.showLabels,
              onChanged: notifier.setShowLabels,
            ),
            if (onExpandAll != null || onCollapseAll != null)
              Padding(
                padding: pad,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.unfold_more),
                        label: const Text('Expand all'),
                        onPressed: onExpandAll == null
                            ? null
                            : () {
                                onExpandAll!();
                                Navigator.of(context).pop();
                              },
                      ),
                    ),
                    SizedBox(width: UIConstants.s(12)),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.unfold_less),
                        label: const Text('Collapse all'),
                        onPressed: onCollapseAll == null
                            ? null
                            : () {
                                onCollapseAll!();
                                Navigator.of(context).pop();
                              },
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
