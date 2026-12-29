// Browser view options: card size, labels, the path bar. Expand and
// collapse all sections are in the section headers' menu.
//
// port: ui/views/base_browser.py (cycle_card_size, _toggle_labels),
//       ui/views/feed_browser.py (toggle_labels)
// Phones get a bottom sheet; wide windows get a popover anchored under the
// button that opened it (what mouse users expect). Same controls in both.
// Keyboard shortcuts and the header context menu come with step 8.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../core/platform/card_scale.dart';
import '../../data/providers.dart';
import '../components/adaptive_panel.dart';
import '../components/scale_stepper.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import 'browse_trail.dart';

/// The breadcrumb row's switch.

/// The card size one step larger ([direction] 1) or smaller (-1); false
/// at a limit. Python cycle_card_size (Z) went S, M, L, then S again; the
/// sizes are percentages here, so Z steps up and Shift+Z down.
bool stepCardScale(WidgetRef ref, int direction) {
  final current = ref.read(settingsProvider).cardScale;
  final next = kCardScaleRange.stepped(current, direction);
  if (next == current) return false;
  ref.read(settingsProvider.notifier).setCardScale(next);
  return true;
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
  bool pathBar = false,
}) =>
    showAdaptivePanel<void>(
      anchorContext,
      builder: (_) => _ViewOptions(
        pathBar: pathBar,
        paged: paged,
        onPagedChanged: onPagedChanged,
      ),
    );

class _ViewOptions extends ConsumerStatefulWidget {
  final bool? paged;
  final ValueChanged<bool>? onPagedChanged;
  final bool pathBar;
  const _ViewOptions({this.paged, this.onPagedChanged, this.pathBar = false});

  @override
  ConsumerState<_ViewOptions> createState() => _ViewOptionsState();
}

class _ViewOptionsState extends ConsumerState<_ViewOptions> {
  late bool? _paged = widget.paged;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final colors = ref.watch(themeProvider).colors;
    final label = TextStyle(color: colors['content_secondary'], fontSize: UIConstants.fontSizeSectionHeader);
    final pad = EdgeInsets.symmetric(horizontal: UIConstants.s(20), vertical: UIConstants.s(8));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: UIConstants.s(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: pad, child: Text(context.l10n.viewCardSize, style: label)),
            Padding(
              padding: pad,
              child: Align(
                alignment: Alignment.centerLeft,
                child: ScaleStepper(
                  value: settings.cardScale,
                  range: kCardScaleRange,
                  onChanged: notifier.setCardScale,
                  colors: colors,
                  keyPrefix: 'card-scale',
                  downTooltip: context.l10n.librarySmallerCards,
                  upTooltip: context.l10n.libraryLargerCards,
                  resetLabel: context.l10n.commonReset,
                ),
              ),
            ),
            if (_paged != null && widget.onPagedChanged != null) ...[
              Padding(padding: pad, child: Text(context.l10n.viewDisplay, style: label)),
              Padding(
                padding: pad,
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, icon: const Icon(Icons.view_stream), label: Text(context.l10n.viewScrolled)),
                    ButtonSegment(value: true, icon: const Icon(Icons.auto_stories), label: Text(context.l10n.viewPaged)),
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
              title: Text(context.l10n.viewShowLabels),
              value: settings.showLabels,
              onChanged: notifier.setShowLabels,
            ),
            if (widget.pathBar)
              SwitchListTile(
                contentPadding: pad,
                title: Text(context.l10n.viewShowPathBar),
                value: showBreadcrumbs(ref),
                onChanged: notifier.setShowPathBar,
              ),
          ],
        ),
      ),
    );
  }
}
