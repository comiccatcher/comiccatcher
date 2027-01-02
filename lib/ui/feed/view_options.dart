// Browser view options, a settings panel: the path bar, card labels and
// size, and the catalog's display. Expand and collapse all sections are in
// the section headers' menu.
//
// port: ui/views/base_browser.py (cycle_card_size, _toggle_labels),
//       ui/views/feed_browser.py (toggle_labels)
// Phones get a bottom sheet; wide windows get a popover anchored under the
// button that opened it (what mouse users expect). Same settings in both.
// Keyboard shortcuts and the header context menu come with step 8.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../core/platform/card_scale.dart';
import '../../data/local/database.dart'
    show kCatalogLayoutCards, kCatalogLayoutLists, kCatalogLayoutMixed, kLabelFocusSent, kLabelFocusSeries;
import '../../data/providers.dart';
import '../../core/platform/app_mode.dart';
import '../components/adaptive_panel.dart';
import '../components/settings_panel.dart';
import '../components/scale_stepper.dart';
import '../style/theme_manager.dart';
import 'browse_trail.dart';

/// The View Options popovers' width, the catalogs' and the library's
/// (before UI scaling): wider than the default for their longer lines.
const double kViewOptionsWidth = 400;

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
/// [paged] and [onPagedChanged] add the scrolled / paged choice (Python
/// P key and header buttons); [skipDetail] and [onSkipDetailChanged] the
/// catalog's Skip Book Details (also in its edit dialog). Both are saved
/// per feed by the caller.
/// [pathBar]: the switch for the breadcrumb row (where the layout has one).
/// [cardSize]: the card size stepper (not where cards keep one size: a
/// book's page). A catalog row is shown where given.
Future<void> showViewOptions(
  BuildContext anchorContext, {
  bool? paged,
  ValueChanged<bool>? onPagedChanged,
  bool? skipDetail,
  ValueChanged<bool>? onSkipDetailChanged,
  String? labelFocus,
  ValueChanged<String>? onLabelFocusChanged,
  String? layout,
  ValueChanged<String>? onLayoutChanged,
  bool pathBar = false,
  bool cardSize = true,
  bool opds12 = false,
}) =>
    showAdaptivePanel<void>(
      anchorContext,
      width: kViewOptionsWidth,
      builder: (_) => _ViewOptions(
        pathBar: pathBar,
        cardSize: cardSize,
        paged: paged,
        onPagedChanged: onPagedChanged,
        skipDetail: skipDetail,
        onSkipDetailChanged: onSkipDetailChanged,
        labelFocus: labelFocus,
        onLabelFocusChanged: onLabelFocusChanged,
        layout: layout,
        onLayoutChanged: onLayoutChanged,
        opds12: opds12,
      ),
    );

/// A settings panel, as the reader's: General (the path bar), Cards
/// (labels, size: shared with the library) and This Catalog (its display,
/// saved for it alone).
class _ViewOptions extends ConsumerStatefulWidget {
  final bool? paged;
  final ValueChanged<bool>? onPagedChanged;
  final bool? skipDetail;
  final ValueChanged<bool>? onSkipDetailChanged;
  final String? labelFocus;
  final ValueChanged<String>? onLabelFocusChanged;
  final String? layout;
  final ValueChanged<String>? onLayoutChanged;
  final bool pathBar;

  /// The card size stepper (see [showViewOptions]).
  final bool cardSize;

  /// The page is OPDS 1.2: what needs OPDS 2 is greyed out.
  final bool opds12;
  const _ViewOptions({
    this.paged,
    this.onPagedChanged,
    this.skipDetail,
    this.onSkipDetailChanged,
    this.labelFocus,
    this.onLabelFocusChanged,
    this.layout,
    this.onLayoutChanged,
    this.pathBar = false,
    this.cardSize = true,
    this.opds12 = false,
  });

  @override
  ConsumerState<_ViewOptions> createState() => _ViewOptionsState();
}

class _ViewOptionsState extends ConsumerState<_ViewOptions> {
  late bool? _paged = widget.paged;
  late bool? _skipDetail = widget.skipDetail;
  late String? _labelFocus = widget.labelFocus;
  late String? _layout = widget.layout;

  /// The open choice's page (null: the list).
  String? _page;

  void _back() => setState(() => _page = null);

  void _setPaged(bool paged) {
    setState(() => _paged = paged);
    widget.onPagedChanged!(paged);
  }

  void _setLabelFocus(String focus) {
    setState(() => _labelFocus = focus);
    widget.onLabelFocusChanged!(focus);
  }

  void _setLayout(String layout) {
    setState(() => _layout = layout);
    widget.onLayoutChanged!(layout);
  }

  void _setSkipDetail(bool skip) {
    setState(() => _skipDetail = skip);
    widget.onSkipDetailChanged!(skip);
  }

  /// The catalog's layout.
  ChoiceSetting _layoutChoice(AppLocalizations l, String layout) {
    const icons = {kCatalogLayoutCards: 'view_grid', kCatalogLayoutMixed: 'view_mixed', kCatalogLayoutLists: 'list'};
    SettingOption option(String choice, String label, {String? note}) => SettingOption(
          label: label,
          icon: icons[choice],
          note: note,
          selected: layout == choice,
          onSelected: () => _setLayout(choice),
        );
    return ChoiceSetting(
      id: 'layout',
      icon: icons[layout],
      label: l.viewLayout,
      options: [
        option(kCatalogLayoutCards, l.viewLayoutCards),
        option(kCatalogLayoutMixed, l.viewLayoutMixed, note: l.viewLayoutMixedDetail),
        option(kCatalogLayoutLists, l.viewLayoutLists),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final colors = ref.watch(themeProvider).colors;
    final paged = _paged;
    return PopScope(
      // Back: from a page to the list first.
      canPop: _page == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: SettingsPanel(
        colors: colors,
        title: l.browserViewOptions,
        page: _page,
        sheet: null,
        tv: ref.watch(appModeProvider) == AppMode.tv,
        onOpen: (id) => setState(() => _page = id),
        onBack: _back,
        onClose: () => Navigator.of(context).pop(),
        groups: [
          if (widget.pathBar)
            SettingsGroup(l.viewSectionGeneral, [
              SwitchSetting(
                  icon: 'folder', label: l.viewShowPathBar, value: showBreadcrumbs(ref), onChanged: notifier.setShowPathBar),
            ]),
          SettingsGroup(l.viewSectionCards, [
            SwitchSetting(icon: 'label', label: l.viewShowLabels, value: settings.showLabels, onChanged: notifier.setShowLabels),
            // A scale nudged while watching the cards: a stepper, at hand.
            if (widget.cardSize)
              ControlSetting(
                icon: 'card_medium',
                label: l.viewCardSize,
                control: ScaleStepper(
                  value: settings.cardScale,
                  range: kCardScaleRange,
                  onChanged: notifier.setCardScale,
                  colors: colors,
                  keyPrefix: 'card-scale',
                  downTooltip: l.librarySmallerCards,
                  upTooltip: l.libraryLargerCards,
                ),
              ),
          ]),
          if ((paged != null && widget.onPagedChanged != null) ||
              (_layout != null && widget.onLayoutChanged != null) ||
              (_labelFocus != null && widget.onLabelFocusChanged != null) ||
              (_skipDetail != null && widget.onSkipDetailChanged != null))
            SettingsGroup(l.viewSectionCatalog, [
              if (paged != null && widget.onPagedChanged != null)
                ChoiceSetting(
                  id: 'display',
                  icon: paged ? 'paging' : 'scrolling',
                  label: l.viewDisplay,
                  options: [
                    SettingOption(label: l.viewScrolled, icon: 'scrolling', selected: !paged, onSelected: () => _setPaged(false)),
                    SettingOption(label: l.viewPaged, icon: 'paging', selected: paged, onSelected: () => _setPaged(true)),
                  ],
                ),
              if (_layout case final layout? when widget.onLayoutChanged != null)
                _layoutChoice(l, layout),
              if (_labelFocus case final focus? when widget.onLabelFocusChanged != null)
                ChoiceSetting(
                  id: 'label-focus',
                  // A 1.2 series has no number to lead with.
                  enabled: !widget.opds12,
                  icon: focus == kLabelFocusSeries ? 'focus_series' : 'focus_title',
                  label: l.libraryLabelFocus,
                  options: [
                    SettingOption(
                        label: l.catalogLabelAsSent,
                        icon: 'focus_title',
                        selected: focus != kLabelFocusSeries,
                        onSelected: () => _setLabelFocus(kLabelFocusSent)),
                    SettingOption(
                        label: l.librarySeries,
                        icon: 'focus_series',
                        selected: focus == kLabelFocusSeries,
                        onSelected: () => _setLabelFocus(kLabelFocusSeries)),
                  ],
                ),
              if (_skipDetail case final skip? when widget.onSkipDetailChanged != null)
                SwitchSetting(icon: 'book', label: l.catalogSkipDetail, value: skip, onChanged: _setSkipDetail),
            ]),
        ],
      ),
    );
  }
}
