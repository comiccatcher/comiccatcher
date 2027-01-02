// The library's view preferences, a settings panel as the catalog's view
// options: View (mode, grouping), Sort, and Cards (labels and size shared
// with the catalogs, then the label focus). A bottom sheet on a phone, a
// popover under the button on wider windows.
//
// port: ui/views/library.py's toolbar (view mode, group by, sort, label
//       focus, card size), its icons.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../feed/view_options.dart' show kViewOptionsWidth;
import '../../core/platform/app_mode.dart';
import '../../core/platform/card_scale.dart';
import '../../data/local/database.dart' show kCatalogLayoutCards, kCatalogLayoutLists;
import '../../data/providers.dart';
import '../../l10n/l10n.dart';
import '../components/adaptive_panel.dart';
import '../components/scale_stepper.dart';
import '../components/settings_panel.dart';
import '../style/theme_manager.dart';

/// The label focus's values (a card's first line: its series, or its
/// title).
const String kLabelFocusSeries = 'series';
const String kLabelFocusTitle = 'title';

/// Shows the library's view preferences for the button whose context is
/// [anchorContext].
Future<void> showLibraryViewOptions(BuildContext anchorContext) =>
    showAdaptivePanel<void>(anchorContext, width: kViewOptionsWidth, builder: (_) => const _LibraryViewOptions());

class _LibraryViewOptions extends ConsumerStatefulWidget {
  const _LibraryViewOptions();

  @override
  ConsumerState<_LibraryViewOptions> createState() => _LibraryViewOptionsState();
}

class _LibraryViewOptionsState extends ConsumerState<_LibraryViewOptions> {
  /// The open choice's page (null: the list).
  String? _page;

  void _back() => setState(() => _page = null);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final colors = ref.watch(themeProvider).colors;
    final grouped = settings.viewMode == kViewModeGroup;
    // Lists: no cards to label or size.
    final cards = settings.libraryLayout == kCatalogLayoutCards;
    SettingOption option(String label, bool selected, VoidCallback onSelected, [String? icon]) =>
        SettingOption(label: label, selected: selected, onSelected: onSelected, icon: icon);
    const viewIcons = {kViewModeFile: 'view_file', kViewModeGrid: 'view_grid', kViewModeGroup: 'view_group'};
    const sortIcons = {kSortAlpha: 'sort_alpha', kSortAddedDate: 'sort_added', kSortPubDate: 'sort_date', kSortLastRead: 'clock'};
    final sortLabels = {
      kSortAlpha: l.librarySortAlpha,
      kSortAddedDate: l.libraryDateAdded,
      kSortPubDate: l.libraryPublicationDate,
      kSortLastRead: l.libraryLastRead,
    };
    final groupLabels = {
      kGroupBySeries: l.librarySeries,
      kGroupByPublisher: l.libraryPublisher,
      kGroupByWriter: l.libraryWriter,
      kGroupByArtist: l.libraryArtist,
    };
    return PopScope(
      // Back: from a page to the list first.
      canPop: _page == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: SettingsPanel(
        colors: colors,
        title: l.libraryViewPreferences,
        page: _page,
        sheet: null,
        tv: ref.watch(appModeProvider) == AppMode.tv,
        onOpen: (id) => setState(() => _page = id),
        onBack: _back,
        onClose: () => Navigator.of(context).pop(),
        groups: [
          SettingsGroup(l.librarySectionView, [
            // As a catalog's, less Mixed (view_options.dart).
            ChoiceSetting(
              id: 'layout',
              icon: cards ? 'view_grid' : 'list',
              label: l.viewLayout,
              options: [
                option(l.viewLayoutCards, cards, () => notifier.setLibraryLayout(kCatalogLayoutCards), 'view_grid'),
                option(l.viewLayoutLists, !cards, () => notifier.setLibraryLayout(kCatalogLayoutLists), 'list'),
              ],
            ),
            ChoiceSetting(
              id: 'view',
              icon: viewIcons[settings.viewMode] ?? viewIcons[kDefaultViewMode],
              label: l.libraryViewMode,
              options: [
                option(l.libraryFileMode, settings.viewMode == kViewModeFile, () => notifier.setViewMode(kViewModeFile),
                    viewIcons[kViewModeFile]),
                option(l.libraryGridMode, settings.viewMode == kViewModeGrid, () => notifier.setViewMode(kViewModeGrid),
                    viewIcons[kViewModeGrid]),
                option(l.libraryGroupMode, settings.viewMode == kViewModeGroup, () => notifier.setViewMode(kViewModeGroup),
                    viewIcons[kViewModeGroup]),
              ],
            ),
            // Grouping: only in the grouped view. Its choices have no
            // icons (none says a writer or an artist well).
            ChoiceSetting(
              id: 'group-by',
              icon: 'layers',
              label: l.libraryGroupBy,
              enabled: grouped,
              options: [
                for (final MapEntry(key: by, value: label) in groupLabels.entries)
                  option(label, settings.groupBy == by, () => notifier.setGroupBy(by)),
              ],
            ),
            SwitchSetting(
              icon: 'group_misc',
              label: l.libraryMiscGrouping,
              value: settings.showMiscGroup,
              onChanged: notifier.setShowMiscGroup,
              enabled: grouped,
            ),
            // Not the cards' alone: a list's rows too.
            ChoiceSetting(
              id: 'label-focus',
              icon: settings.labelFocus == kLabelFocusTitle ? 'focus_title' : 'focus_series',
              label: l.libraryLabelFocus,
              options: [
                option(l.librarySeries, settings.labelFocus == kLabelFocusSeries,
                    () => notifier.setLabelFocus(kLabelFocusSeries), 'focus_series'),
                option(l.libraryTitleLabel, settings.labelFocus == kLabelFocusTitle,
                    () => notifier.setLabelFocus(kLabelFocusTitle), 'focus_title'),
              ],
            ),
            // As a catalog's (view_options.dart).
            SwitchSetting(
              icon: 'book',
              label: l.catalogSkipDetail,
              value: settings.librarySkipDetail,
              onChanged: notifier.setLibrarySkipDetail,
            ),
          ]),
          SettingsGroup(l.librarySectionSort, [
            ChoiceSetting(
              id: 'sort-by',
              icon: sortIcons[settings.librarySortOrder] ?? sortIcons[kSortAlpha],
              label: l.librarySortBy,
              options: [
                for (final MapEntry(key: by, value: label) in sortLabels.entries)
                  option(label, settings.librarySortOrder == by, () => notifier.setLibrarySortOrder(by), sortIcons[by]),
              ],
            ),
            ChoiceSetting(
              id: 'sort-direction',
              icon: settings.librarySortAscending ? 'sort_asc' : 'sort_desc',
              label: l.librarySortDirection,
              options: [
                option(l.libraryAscending, settings.librarySortAscending, () => notifier.setLibrarySortAscending(true),
                    'sort_asc'),
                option(l.libraryDescending, !settings.librarySortAscending, () => notifier.setLibrarySortAscending(false),
                    'sort_desc'),
              ],
            ),
          ]),
          SettingsGroup(l.viewSectionCards, [
            SwitchSetting(
                icon: 'label',
                label: l.libraryShowLabels,
                value: settings.showLabels,
                onChanged: notifier.setShowLabels,
                enabled: cards),
            // A scale nudged while watching the cards: a stepper, at hand.
            ControlSetting(
              icon: 'card_medium',
              label: l.libraryCardSize,
              enabled: cards,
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
        ],
      ),
    );
  }
}
