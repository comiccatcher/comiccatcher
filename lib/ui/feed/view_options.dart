// Browser view options: card size, labels, the path bar, expand/collapse all
// sections.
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
import 'browse_trail.dart';

/// The breadcrumb row's switch.
const String kShowPathBarLabel = 'Show path bar';

/// Card sizes in cycle order (Python `cycle_card_size`).
const List<String> kCardSizes = [kCardSizeSmall, kCardSizeMedium, kCardSizeLarge];

/// Python cycle_card_size (Z): S, M, L, then S again.
void cycleCardSize(WidgetRef ref) {
  final i = kCardSizes.indexOf(ref.read(settingsProvider).cardSize);
  ref.read(settingsProvider.notifier).setCardSize(kCardSizes[(i + 1) % kCardSizes.length]);
}

/// Python toggle_labels (T).
void toggleCardLabels(WidgetRef ref) =>
    ref.read(settingsProvider.notifier).setShowLabels(!ref.read(settingsProvider).showLabels);

/// Shows the view options for the browser. [anchorContext] is the context
/// of the button that opened them.
/// [paged] and [onPagedChanged] add the scrolled / paged switch (Python
/// P key and header buttons); it is saved per feed by the caller.
/// [pathBar]: the switch for the breadcrumb row (where the layout has one).
Future<void> showViewOptions(
  BuildContext anchorContext, {
  bool? paged,
  ValueChanged<bool>? onPagedChanged,
  VoidCallback? onExpandAll,
  VoidCallback? onCollapseAll,
  bool pathBar = false,
}) =>
    showAdaptivePanel<void>(
      anchorContext,
      builder: (_) => _ViewOptions(
        pathBar: pathBar,
        paged: paged,
        onPagedChanged: onPagedChanged,
        onExpandAll: onExpandAll,
        onCollapseAll: onCollapseAll,
      ),
    );

class _ViewOptions extends ConsumerStatefulWidget {
  final bool? paged;
  final ValueChanged<bool>? onPagedChanged;
  final VoidCallback? onExpandAll;
  final VoidCallback? onCollapseAll;
  final bool pathBar;
  const _ViewOptions({this.paged, this.onPagedChanged, this.onExpandAll, this.onCollapseAll, this.pathBar = false});

  @override
  ConsumerState<_ViewOptions> createState() => _ViewOptionsState();
}

class _ViewOptionsState extends ConsumerState<_ViewOptions> {
  late bool? _paged = widget.paged;

  VoidCallback? get onExpandAll => widget.onExpandAll;
  VoidCallback? get onCollapseAll => widget.onCollapseAll;

  @override
  Widget build(BuildContext context) {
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
                // No check mark: it made "Medium" wrap onto two lines when
                // selected; the fill already shows the choice.
                showSelectedIcon: false,
                onSelectionChanged: (s) => notifier.setCardSize(s.first),
              ),
            ),
            if (_paged != null && widget.onPagedChanged != null) ...[
              Padding(padding: pad, child: Text('Display', style: label)),
              Padding(
                padding: pad,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, icon: Icon(Icons.view_stream), label: Text('Scrolled')),
                    ButtonSegment(value: true, icon: Icon(Icons.auto_stories), label: Text('Paged')),
                  ],
                  selected: {_paged!},
                  onSelectionChanged: (v) {
                    setState(() => _paged = v.first);
                    widget.onPagedChanged!(v.first);
                  },
                ),
              ),
            ],
            SwitchListTile(
              contentPadding: pad,
              title: const Text('Show labels'),
              value: settings.showLabels,
              onChanged: notifier.setShowLabels,
            ),
            if (widget.pathBar)
              SwitchListTile(
                contentPadding: pad,
                title: const Text(kShowPathBarLabel),
                value: showBreadcrumbs(ref),
                onChanged: notifier.setShowPathBar,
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
