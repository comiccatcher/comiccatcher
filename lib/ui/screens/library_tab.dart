import 'library_view_options.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../../l10n/l10n.dart';
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/local/local_covers.dart';
import '../../data/local/library_scanner.dart' show ScanPhase;
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../../core/platform/app_mode.dart';
import '../keys/tv_focus.dart';
import '../components/book_card.dart';
import '../components/card_grid.dart';
import '../feed/book_list_row.dart';
import '../style/window_size.dart';
import '../feed/browse_trail.dart'
    show kCompactHeaderFeedIconGap, kCompactHeaderFeedIconSize, kHeaderFeedIconGap, kHeaderFeedIconSize;
import '../feed/cover_image.dart' show FileCoverImage;
import '../feed/nav_list_row.dart';
import '../components/grouped_section.dart';
import '../components/section_header.dart' show kCollapseAllIcon, kExpandAllIcon;
import 'tv_upload_screen.dart';
import '../components/mini_detail_popover.dart';
import '../components/confirm_dialog.dart';
import 'comic_detail_view.dart';
import '../../data/local/comicbox.dart';
import '../../data/library/library_store.dart';
import '../components/app_storage_comics.dart';
import '../platform/pick_folder.dart';
import '../keys/view_help.dart';
import '../style/header_theme.dart';
import '../components/header_overflow_menu.dart';
import '../../core/feed/card_cursor.dart';
import '../../core/feed/card_selection.dart';
import '../../core/metadata/comic_labels.dart' show LabelFocus;
import '../../data/reader/reader_book.dart' show LocalReaderBook, localReaderShelf;
import '../reader/reader_screen.dart';
import '../components/page_address.dart' show IconInText, kIconMark, kTvPageIcon;
import '../components/selection_bar.dart';
import '../components/tab_navigator.dart';
import '../window_title.dart' show kLibrarySection;
import '../feed/card_cursor_controller.dart';
import '../feed/card_keyboard.dart';
import '../feed/card_size_gestures.dart';
import '../feed/view_options.dart';
import '../components/downloads_button.dart';
import '../../core/util/natural_compare.dart';
import '../../core/metadata/formatting.dart' show formatLibraryMetadata, formatRanges, wholeIssueNumber;
import '../../data/local/comic_metadata.dart';

/// Scan Library: a folder with sync arrows (Lucide folder-sync), not the
/// view reload's single arrow (kReloadIcon).
const String kScanLibraryIcon = 'folder_sync';

class LibraryTab extends ConsumerStatefulWidget {
  const LibraryTab({super.key});

  @override
  ConsumerState<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends ConsumerState<LibraryTab> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return TabNavigator(
      section: kLibrarySection,
      navigatorKey: _navigatorKey,
      first: (context) => const LibraryScreen(),
    );
  }
}

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  /// Select mode and the comics selected, by file path.
  final CardSelection<String> _selection = CardSelection();
  final ScrollController _scroll = ScrollController();
  late final CardCursorController _cursor = CardCursorController(_scroll);
  // Python: the sort is kept in the settings.
  String get _sortBy => ref.read(settingsProvider).librarySortOrder;
  bool get _sortAscending => ref.read(settingsProvider).librarySortAscending;

  /// The Folders view's folder, relative to the library ('' its root).
  String _currentDir = '';
  final FocusNode _focusNode = FocusNode();

  /// TV mode: the header's buttons, Up from the top row of cards.
  final FocusNode _headerFocus = FocusNode(debugLabel: 'library header');

  /// TV: the selection bar's buttons (in select mode, between the header
  /// and the cards).
  final FocusNode _barFocus = FocusNode(debugLabel: 'library selection bar');

  bool get _tv => ref.watch(appModeProvider) == AppMode.tv;
  final Map<String, bool> _collapsedSections = {};

  /// Python showEvent with _is_dirty set at start: the library is scanned
  /// when first shown.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scan();
    });
  }

  /// TV: Down from the header: the selection bar (in select mode), else
  /// the cards.
  void _fromHeader() {
    if (!_selection.on || !TvRow.enter(_barFocus)) _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _headerFocus.dispose();
    _barFocus.dispose();
    _cursor.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Python LocalLibraryView get_help_popover_*.
  @override
  Widget build(BuildContext context) => ViewHelp(
        title: context.l10n.libraryHelpTitle,
        sections: cardKeysHelp(
          context.l10n,
          layout: context.l10n.libraryHelpLayout,
          bulk: context.l10n.libraryHelpBulk,
          followLink: false,
          extra: [
            ('G', context.l10n.libraryHelpGrouping),
            ('R', context.l10n.libraryHelpMarkRead),
            ('U', context.l10n.libraryHelpMarkUnread),
            ('Esc', context.l10n.libraryHelpEscape),
          ],
        ),
        onBack: _goBack,
        // Python refresh_and_scan.
        onRefresh: () {
          if (!ref.read(scanStateProvider).isScanning) _scan();
        },
        // Android's back as Esc: while there is a selection to leave or a
        // folder to go up from, it does that rather than leave the app.
        child: PopScope(
          canPop: !_backStaysHere(ref.watch(settingsProvider).viewMode, ref.watch(libraryFoldersProvider)),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _goBack();
          },
          child: _buildView(context),
        ),
      );

  /// Esc has something to do here: leave select mode, or go up a folder.
  bool _backStaysHere(String viewMode, Iterable<String> folders) =>
      _selection.on || (viewMode == kViewModeFile && folders.contains(_currentDir) && _currentDir.isNotEmpty);

  /// Esc: leave selection, or go up a folder (Python go_up).
  void _goBack() {
    final dir = _effectiveDir();
    if (_selection.on) {
      _setSelecting(false);
    } else if (ref.read(settingsProvider).viewMode == kViewModeFile && dir.isNotEmpty) {
      _goUp(dir);
    }
  }

  void _goUp(String dir) {
    setState(() => _currentDir = parentOf(dir));
    _focusNode.requestFocus();
  }

  Widget _buildView(BuildContext context) {
    // A phone's header: a smaller logo (as a catalog's).
    final compact = WindowSizeClass.of(context).isCompact;
    final comicsAsync = ref.watch(comicsStreamProvider);
    final scanState = ref.watch(scanStateProvider);
    final dataDirAsync = ref.watch(appDataDirProvider);
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    final settings = ref.watch(settingsProvider);
    ref.watch(libraryFoldersProvider);
    ref.watch(appStorageLibraryDirProvider);

    double s(double val) => UIConstants.s(val);

    return CardKeyboard(
          focusNode: _focusNode,
          cursor: _cursor,
          tv: _tv,
          header: _selection.on ? _barFocus : _headerFocus,
          actions: CardKeyActions(
            shapes: _cursorShapes,
            open: _openSpot,
            menu: _menuSpot,
            toggleSelected: (spot) {
              if (_shelfItem(spot) case final Comic comic) _toggleSelected(comic.filePath);
            },
            selecting: _selection.on,
            toggleSelecting: () => _setSelecting(!_selection.on),
            bulkKeys: {
              LogicalKeyboardKey.keyD: _bulkDelete,
              LogicalKeyboardKey.keyR: () => _bulkMarkRead(true),
              LogicalKeyboardKey.keyU: () => _bulkMarkRead(false),
            },
            viewKeys: _viewKeys,
            shiftViewKeys: {LogicalKeyboardKey.keyZ: (_) => stepCardScale(ref, -1)},
            toggleSection: _toggleGroup,
          ),
          child: Scaffold(
            backgroundColor: colors['bg_main'],
            appBar: TvHeader(
        node: _headerFocus,
        onExit: _fromHeader,
        enabled: _tv,
        child: AppBar(
        leading: (settings.viewMode == kViewModeFile && _effectiveDir().isNotEmpty
                ? IconButton(
                    icon: AppIcon('back', size: headerIconSize(context, 24.0)),
                    onPressed: () => _goUp(_effectiveDir()),
                  )
                : null),
        // The app's logo, where a catalog's header has the catalog's; the
        // title, then the view in smaller muted text (cut short first).
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          Image.asset(kAppIconAsset,
              key: const Key('library-header-logo'),
              width: UIConstants.s(compact ? kCompactHeaderFeedIconSize : kHeaderFeedIconSize),
              height: UIConstants.s(compact ? kCompactHeaderFeedIconSize : kHeaderFeedIconSize)),
          SizedBox(width: UIConstants.s(compact ? kCompactHeaderFeedIconGap : kHeaderFeedIconGap)),
          Flexible(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: context.l10n.libraryTitle),
                TextSpan(
                  text: ' · ${libraryViewLabel(context.l10n, settings.viewMode, settings.groupBy)}',
                  style: TextStyle(fontSize: headerDetailSize(context), color: colors['content_secondary']),
                ),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: headerTitleSize(context),
                color: colors['content_primary'],
              ),
            ),
          ),
        ]),
        actions: [
          // TV mode: comics sent from another device's browser.
          if (_tv)
            IconButton(
              icon: Icon(kTvPageIcon, size: headerIconSize(context, 24.0), color: colors['brand_primary']),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TvUploadScreen())),
              tooltip: context.l10n.tvUploadTitle,
            ),
          const DownloadsButton(),
          if (foldHeaderActions(context)) ...[
            HeaderOverflowMenu(
              items: (_) => [
                MenuItemButton(
                  leadingIcon: _selection.on ? Icon(Icons.check, size: s(18.0)) : AppIcon('select', size: s(18.0)),
                  onPressed: () => _setSelecting(!_selection.on),
                  child: Text(context.l10n.selectMode, style: TextStyle(fontSize: s(14.0))),
                ),
                MenuItemButton(
                  leadingIcon: AppIcon(kScanLibraryIcon, size: s(18.0)),
                  onPressed: scanState.isScanning ? null : _scan,
                  child: Text(context.l10n.libraryScan, style: TextStyle(fontSize: s(14.0))),
                ),
                // On a phone: a sheet (no anchor needed).
                MenuItemButton(
                  leadingIcon: AppIcon('sliders', size: s(18.0)),
                  onPressed: () => showLibraryViewOptions(context),
                  child: Text(context.l10n.libraryViewPreferences, style: TextStyle(fontSize: s(14.0))),
                ),
              ],
            ),
          ] else ...[
            // Python btn_select: checkable.
            IconButton(
              tooltip: context.l10n.selectMode,
              isSelected: _selection.on,
              icon: AppIcon('select', size: headerIconSize(context, 24.0), color: colors['content_primary']),
              selectedIcon: AppIcon('select', size: headerIconSize(context, 24.0), color: colors['brand_primary']),
              onPressed: () => _setSelecting(!_selection.on),
            ),

            IconButton(
              icon: AppIcon(kScanLibraryIcon, size: headerIconSize(context, 24.0)),
              onPressed: scanState.isScanning ? null : _scan,
              tooltip: context.l10n.libraryScan,
            ),
            // Last: its panel drops flush with the window's edge.
            Builder(
              builder: (anchor) => IconButton(
                icon: AppIcon('sliders', size: headerIconSize(context, 24.0)),
                tooltip: context.l10n.libraryViewPreferences,
                onPressed: () => showLibraryViewOptions(anchor),
              ),
            ),
          ],
        ],
      )),
      body: Column(children: [
        if (_selection.on)
          SelectionBar(
            count: _selection.count,
            colors: colors,
            onCancel: () => _setSelecting(false),
            tvNode: _tv ? _barFocus : null,
            tvDown: _focusNode.requestFocus,
            tvUp: () => TvHeader.enter(_headerFocus),
            actions: [
              SelectionBarAction(label: context.l10n.commonMarkRead, iconName: 'action_read', onPressed: () => _bulkMarkRead(true)),
              SelectionBarAction(label: context.l10n.commonMarkUnread, iconName: 'action_unread', onPressed: () => _bulkMarkRead(false)),
              SelectionBarAction(label: context.l10n.libraryDeleteSelected, iconName: 'action_delete', onPressed: _bulkDelete),
            ],
          ),
        // Pinch and Ctrl + wheel resize the cards, as in the catalog browser.
        Expanded(child: CardSizeGestures(
        onStep: (delta) => stepCardScale(ref, delta),
        child: Stack(
        children: [
          comicsAsync.when(
            data: (rawComicsList) {
              if (rawComicsList.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIcon(
                        'library',
                        size: s(64.0),
                        color: colors['content_secondary'],
                      ),
                      SizedBox(height: s(16.0)),
                      Text(
                        context.l10n.libraryEmpty,
                        style: TextStyle(
                          fontSize: s(18.0),
                          color: colors['content_primary'],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (_inAppStorage(settings)) ...[
                        SizedBox(height: s(8.0)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: UIConstants.layoutMarginDefault),
                          child: Text(
                            context.l10n.folderChooseHint,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: s(14.0), color: colors['content_secondary']),
                          ),
                        ),
                        SizedBox(height: s(16.0)),
                        OutlinedButton(
                          onPressed: () => changeLibraryFolder(context, ref, pickFolder),
                          child: Text(context.l10n.folderChoose, style: TextStyle(color: colors['content_primary'])),
                        ),
                      ] else ...[
                      SizedBox(height: s(8.0)),
                      if (_tv)
                        _tvEmptyHint(colors)
                      else
                      Text(
                        context.l10n.libraryEmptyHint,
                        style: TextStyle(
                          fontSize: s(14.0),
                          color: colors['content_secondary'],
                        ),
                      ),
                      SizedBox(height: s(8.0)),
                      Text(
                        context.l10n.libraryFolder(ref.read(libraryStoreProvider).displayRoot(appStorage: appStorageName(context.l10n))),
                        style: TextStyle(
                          fontSize: s(12.0),
                          fontStyle: FontStyle.italic,
                          color: colors['content_secondary'],
                        ),
                      ),
                      ],
                    ],
                  ),
                );
              }

              final comicsList = _sortComics(rawComicsList);
              final shelves = _shelves(comicsList, settings);
              final dataDir = dataDirAsync.value;
              Widget card(int section, int index) =>
                  _card((section: section, index: index), shelves[section], settings, colors, dataDir);

              if (settings.viewMode == kViewModeFile) {
                final items = shelves.single.items;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(s(12.0)),
                      child: Text('> ${ref.read(libraryStoreProvider).displayPathOf(_effectiveDir(), appStorage: appStorageName(context.l10n))}', style: TextStyle(color: colors['content_secondary'], fontWeight: FontWeight.bold, fontSize: s(14.0))),
                    ),
                    Expanded(
                      child: items.isEmpty
                          ? Center(child: Text(context.l10n.libraryFolderEmpty, style: TextStyle(color: colors['content_secondary'])))
                          : _grid(items.length, settings, (index) => card(0, index)),
                    ),
                  ],
                );
              } else if (settings.viewMode == kViewModeGrid) {
                return _grid(shelves.single.items.length, settings, (index) => card(0, index));
              } else {
                final sortedEntries = _sortedGroups(comicsList, settings);
                return ListView.builder(
                  key: _cursor.viewportKey,
                  controller: _scroll,
                  physics: const CardSizeScrollPhysics(),
                  // Sideways the sections keep the catalog's gutters.
                  padding: EdgeInsets.symmetric(vertical: s(kLibraryListPadding)),
                  itemCount: sortedEntries.length,
                  itemBuilder: (context, groupIndex) {
                    final entry = sortedEntries[groupIndex];
                    final groupName = entry.key;
                    final groupComics = entry.value;

                    final isCollapsed = _collapsedSections[groupName] ?? false;

                    return GroupedSection(
                      // One state per group: without it a group reuses the
                      // state of whichever group was at its position, and
                      // Miscellaneous could come up as a carousel.
                      key: ValueKey('${settings.groupBy}/$groupName'),
                      title: librarySectionTitle(context.l10n, groupName, groupComics, settings.groupBy),
                      metrics: libraryCardMetrics(settings),
                      rowExtent: _lists(settings) ? UIConstants.s(kBookRowHeight) : null,
                      cursor: _cursor,
                      section: groupIndex,
                      initialCollapsed: isCollapsed,
                      onToggleCollapsed: (val) {
                        _collapsedSections[groupName] = val;
                      },
                      itemCount: groupComics.length,
                      gridView: groupName == kMiscGroup,
                      contextMenuItems: [
                        MenuItemButton(
                          leadingIcon: AppIcon(kExpandAllIcon, size: s(18.0)),
                          child: Text(context.l10n.commonExpandAll, style: TextStyle(fontSize: s(14.0))),
                          onPressed: () {
                            setState(() {
                              for (final entry in sortedEntries) {
                                _collapsedSections[entry.key] = false;
                              }
                            });
                          },
                        ),
                        MenuItemButton(
                          leadingIcon: AppIcon(kCollapseAllIcon, size: s(18.0)),
                          child: Text(context.l10n.commonCollapseAll, style: TextStyle(fontSize: s(14.0))),
                          onPressed: () {
                            setState(() {
                              for (final entry in sortedEntries) {
                                _collapsedSections[entry.key] = true;
                              }
                            });
                          },
                        ),
                        MenuItemButton(
                          leadingIcon: AppIcon('action_read', size: s(18.0)),
                          child: Text(context.l10n.libraryMarkGroupRead, style: TextStyle(fontSize: s(14.0))),
                          onPressed: () async {
                            final db = ref.read(databaseProvider);
                            for (final comic in groupComics) {
                              await db.markRead(comic);
                            }
                          },
                        ),
                        MenuItemButton(
                          leadingIcon: AppIcon('action_unread', size: s(18.0)),
                          child: Text(context.l10n.libraryMarkGroupUnread, style: TextStyle(fontSize: s(14.0))),
                          onPressed: () async {
                            final db = ref.read(databaseProvider);
                            for (final comic in groupComics) {
                              await db.markUnread(comic);
                            }
                          },
                        ),
                        MenuItemButton(
                          leadingIcon: AppIcon('action_delete', size: s(18.0), color: colors['status_danger']),
                          child: Text(context.l10n.libraryDeleteGroup, style: TextStyle(color: colors['status_danger'], fontSize: s(14.0))),
                          onPressed: () async {
                            final confirm = await confirmDialog(
                              context,
                              colors: colors,
                              title: context.l10n.libraryConfirmDeletion,
                              message: context.l10n.libraryDeleteGroupMessage(libraryGroupName(context.l10n, groupName)),
                              confirmLabel: context.l10n.commonDelete,
                              destructive: true,
                            );
                            if (confirm) {
                              await _deleteComics([for (final c in groupComics) c.filePath]);
                              ref.read(scanStateProvider.notifier).scan();
                            }
                          },
                        ),
                      ],
                      itemBuilder: (context, index) => card(groupIndex, index),
                    );
                  },
                );
              }
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(
              child: Text(
                context.l10n.libraryLoadError('$err'),
                style: TextStyle(color: colors['status_danger']),
              ),
            ),
          ),
          if (scanState.isScanning)
            _buildScanOverlay(context, scanState, s, colors),
        ],
      ))),
      ]),
    ));
  }

  Widget _buildScanOverlay(
    BuildContext context,
    ScanState state,
    double Function(double) s,
    Map<String, Color> colors,
  ) {
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        child: Center(
          child: Card(
            color: colors['bg_header'],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(s(12.0)),
              side: BorderSide(color: colors['card_border']!, width: s(1.0)),
            ),
            child: Padding(
              padding: EdgeInsets.all(s(24.0)),
              child: SizedBox(
                width: s(280.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.libraryScanning,
                      style: TextStyle(
                        fontSize: s(16.0),
                        fontWeight: FontWeight.bold,
                        color: colors['content_primary'],
                      ),
                    ),
                    SizedBox(height: s(16.0)),
                    if (state.total > 0) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(s(2.0)),
                        child: LinearProgressIndicator(
                          value: state.current / state.total,
                          backgroundColor: colors['bg_item_hover'],
                          color: colors['brand_primary'],
                          minHeight: s(6.0),
                        ),
                      ),
                      SizedBox(height: s(8.0)),
                      Text(
                        context.l10n.libraryScanProgress(state.current, state.total),
                        style: TextStyle(
                          fontSize: s(12.0),
                          fontWeight: FontWeight.bold,
                          color: colors['content_primary'],
                        ),
                      ),
                    ] else ...[
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(colors['brand_primary']!),
                      ),
                    ],
                    SizedBox(height: s(12.0)),
                    Text(
                      scanPhaseText(context.l10n, state),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: s(13.0),
                        color: colors['content_secondary'],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The card at [spot] of [shelf]: a folder or a comic, the cursor's
  /// target.
  Widget _card(CardSpot spot, _Shelf shelf, SettingsState settings, Map<String, Color> colors, String? dataDir) {
    final item = shelf.items[spot.index];
    if (_lists(settings)) {
      final first = spot.index == 0, last = spot.index == shelf.items.length - 1;
      return CardCursorTarget(
        cursor: _cursor,
        spot: spot,
        builder: (context, atCursor) => item is Comic
            ? _comicRow(item, dataDir, colors, settings, shelf.comics, atCursor, first: first, last: last)
            : LinkListRow(
                first: first,
                last: last,
                colors: colors,
                atCursor: atCursor,
                leading: AppIcon('folder', size: UIConstants.s(kNavRowImage), color: colors['content_secondary']),
                title: p.posix.basename(item as String),
                onTap: () => _openFolder(item),
              ),
      );
    }
    return CardCursorTarget(
      cursor: _cursor,
      spot: spot,
      builder: (context, atCursor) => item is Comic
          ? _buildComicCard(context, item, dataDir, colors, settings, shelf.comics, atCursor)
          // Python LibraryCardDelegate: a folder is the folder drawing with
          // the app's logo (its "generic" icon, never a thumbnail).
          : BookCard(
              title: p.posix.basename(item as String),
              metrics: libraryCardMetrics(settings),
              colors: colors,
              isFolder: true,
              branding: appIconBranding,
              atCursor: atCursor,
              onTap: () => _openFolder(item),
            ),
    );
  }

  /// A comic's card labels (Python generate_comic_labels; in Folders the
  /// file's name).
  (String, String) _labelsOf(Comic comic, SettingsState settings) {
    final labelFocus = settings.labelFocus;
    final viewMode = settings.viewMode;
    final meta = {
      'title': comic.title,
      'series': comic.series,
      'issue': comic.issue,
      'volume': comic.volume,
      'year': comic.year,
    };
    final labels = Comicbox.generateComicLabels(meta, labelFocus, unknown: context.l10n.libraryUnknownComic);
    
    final String labelTitle;
    if (viewMode == kViewModeFile) {
      labelTitle = ref.read(libraryStoreProvider).fileNameOf(comic.filePath);
    } else {
      labelTitle = labels['primary'] != null && labels['primary']!.isNotEmpty
          ? labels['primary']!
          : ref.read(libraryStoreProvider).stemOf(comic.filePath);
    }
    
    final subtitle = labels['secondary'] ?? '';
    return (labelTitle, subtitle);
  }

  /// Lists: a comic as a row ([BookRow]), its labels as its card's.
  Widget _comicRow(Comic comic, String? dataDir, Map<String, Color> colors, SettingsState settings, List<Comic> shelf,
      bool atCursor, {required bool first, required bool last}) {
    final coverFile = _coverFileOf(comic, dataDir);
    final (title, line) = _labelsOf(comic, settings);
    return Builder(
      builder: (rowContext) => BookRow(
        first: first,
        last: last,
        colors: colors,
        title: title,
        line: line,
        cover: coverFile == null
            ? null
            : FileCoverImage(
                file: coverFile, displayWidth: UIConstants.s(kBookRowCoverWidth), placeholder: const SizedBox.shrink()),
        progress: readingProgress(comic),
        finished: isFinished(comic),
        atCursor: atCursor,
        selected: _selection.contains(comic.filePath),
        onTap: () => _selection.on ? _toggleSelected(comic.filePath) : _openComic(comic, shelf),
        onMenu: (at) {
          final box = rowContext.findRenderObject();
          if (box is RenderBox) {
            _showComicMenu(comic, bookRowPopoverTarget(rowContext, box.localToGlobal(Offset.zero) & box.size, at), shelf,
                row: true);
          }
        },
      ),
    );
  }

  /// [comic]'s cover file, where its cover has been drawn.
  File? _coverFileOf(Comic comic, String? dataDir) {
    if (dataDir == null) return null;
    final file = File(localCoverPath(dataDir, comic.filePath));
    return file.existsSync() ? file : null;
  }

  /// The library's Layout is Lists.
  bool _lists(SettingsState settings) => settings.libraryLayout == kCatalogLayoutLists;

  Widget _buildComicCard(
    BuildContext context,
    Comic comic,
    String? dataDir,
    Map<String, Color> colors,
    SettingsState settings,
    // The list the card is shown in (Python context_paths).
    List<Comic> shelf,
    bool atCursor,
  ) {
    final coverFile = _coverFileOf(comic, dataDir);
    final (labelTitle, _) = _labelsOf(comic, settings);
    final metrics = libraryCardMetrics(settings);

    void showMenu(BuildContext cardContext) {
      final box = cardContext.findRenderObject();
      if (box is RenderBox) _showComicMenu(comic, box.localToGlobal(Offset.zero) & box.size, shelf);
    }

    return Builder(
      // Python drops the secondary label to let the primary label wrap.
      builder: (cardContext) => BookCard(
        title: labelTitle,
        metrics: metrics,
        colors: colors,
        branding: appIconBranding,
        cover: coverFile == null
            ? null
            : (placeholder) => FileCoverImage(
                  file: coverFile,
                  displayWidth: metrics.width - metrics.boxInsets.horizontal,
                  placeholder: placeholder,
                ),
        progress: readingProgress(comic),
        finished: isFinished(comic),
        atCursor: atCursor,
        selected: _selection.contains(comic.filePath),
        // Python: in select mode a click selects (Qt MultiSelection).
        onTap: () => _selection.on ? _toggleSelected(comic.filePath) : _openComic(comic, shelf),
        // As in the catalog browser: a long press is the right-click.
        onMenu: () => showMenu(cardContext),
      ),
    );
  }

  /// Python _on_item_context_menu: a comic's quick details beside its card
  /// ([target], a global rect). A [row]'s with its cover where the window
  /// has room for it (as a catalog's rows; a card shows its own).
  Future<void> _showComicMenu(Comic comic, Rect target, List<Comic> shelf, {bool row = false}) async {
    final bytes = await ref.read(comicSizeProvider(comic.filePath).future) ?? 0;
    if (!mounted) return;
    final colors = ref.read(themeProvider).colors;
    final (labelTitle, subtitle) = _labelsOf(comic, ref.read(settingsProvider));
    // An action on a selected comic with others acts on them all (as the
    // selection bar's).
    final selected = _selection.contains(comic.filePath);
    final bulk = selected && _selection.count > 1;
    final coverFile = row && coverPopoverFits(MediaQuery.sizeOf(context).width)
        ? _coverFileOf(comic, ref.read(appDataDirProvider).value)
        : null;
    final cover = coverFile == null
        ? null
        : FileCoverImage(
            file: coverFile, displayWidth: UIConstants.s(kPopoverCoverWidth), placeholder: const SizedBox.shrink());
      // Python format_library_metadata, plus the file's size.
      final data = formatLibraryMetadata(libraryMetaOf(comic))..['bytes'] = bytes;
      showMiniDetailPopover(
        context: context,
        colors: colors,
        target: target,
        // Python: no cover in the library's popover.
        showCover: cover != null,
        cover: cover,
        data: data,
        title: labelTitle,
        subtitle: subtitle.isEmpty ? null : subtitle,
        actionsNote: bulk ? context.l10n.popoverAppliesToSelected(_selection.count) : null,
        tv: _tv,
        actions: [
          PopoverAction(
            iconName: 'eye',
            tooltip: context.l10n.commonDetails,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ComicDetailView(localComic: comic, localShelf: shelf),
                ),
              );
            },
          ),
          PopoverAction(
            iconName: 'select',
            tooltip: context.l10n.commonSelect,
            enabled: !selected,
            onPressed: () => setState(() => _selection.add(comic.filePath)),
          ),
          PopoverAction(
            iconName: 'action_read',
            tooltip: context.l10n.commonMarkRead,
            onPressed: bulk ? () => _bulkMarkRead(true) : () => ref.read(databaseProvider).markRead(comic),
          ),
          PopoverAction(
            iconName: 'action_unread',
            tooltip: context.l10n.commonMarkUnread,
            onPressed: bulk ? () => _bulkMarkRead(false) : () => ref.read(databaseProvider).markUnread(comic),
          ),
          PopoverAction(
            iconName: 'action_delete',
            tooltip: context.l10n.commonDelete,
            onPressed: bulk ? _bulkDelete : () async {
              final yes = await confirmDialog(
                context,
                colors: colors,
                title: context.l10n.libraryDeleteComic,
                message: context.l10n.libraryDeleteComicMessage(comic.title ?? context.l10n.libraryThisComic),
                confirmLabel: context.l10n.commonDelete,
                destructive: true,
              );
              if (yes) await _deleteComics([comic.filePath]);
            },
          ),
        ],
      );
  }

  List<Comic> _sortComics(List<Comic> list) {
    final store = ref.read(libraryStoreProvider);
    final sorted = List<Comic>.from(list);
    // A-Z: by the card's main label as shown (Python's rule for its
    // Miscellaneous group; its grid went by series, its folders by file
    // name, both what those cards show), in natural order.
    final settings = ref.read(settingsProvider);
    final labels = Map<Comic, String>.identity();
    if (_sortBy == kSortAlpha) {
      for (final c in list) {
        labels[c] = _labelsOf(c, settings).$1;
      }
    }
    sorted.sort((a, b) {
      int cmp = 0;
      if (_sortBy == kSortAlpha) {
        cmp = naturalCompare(labels[a]!, labels[b]!);
      } else if (_sortBy == kSortLastRead) {
        // Never read counts as read longest ago.
        cmp = (a.lastRead ?? 0).compareTo(b.lastRead ?? 0);
      } else if (_sortBy == kSortAddedDate) {
        cmp = a.fileMtime.compareTo(b.fileMtime);
      } else if (_sortBy == kSortPubDate) {
        final yearA = int.tryParse(a.year ?? '') ?? 0;
        final yearB = int.tryParse(b.year ?? '') ?? 0;
        if (yearA != yearB) {
          cmp = yearA.compareTo(yearB);
        } else {
          final monthA = int.tryParse(a.month ?? '') ?? 0;
          final monthB = int.tryParse(b.month ?? '') ?? 0;
          cmp = monthA.compareTo(monthB);
        }
      }
      if (cmp == 0) {
        final titleA = a.title ?? store.stemOf(a.filePath);
        final titleB = b.title ?? store.stemOf(b.filePath);
        cmp = naturalCompare(titleA, titleB);
      }
      return _sortAscending ? cmp : -cmp;
    });
    return sorted;
  }

  void _scan() => ref.read(scanStateProvider.notifier).scan();

  /// Python toggle_bulk_selection: leaving select mode drops the selection.
  void _setSelecting(bool on) {
    setState(() => _selection.setOn(on));
    _focusNode.requestFocus();
  }

  /// Python keyboard_toggle_bulk_item: select mode on, the comic in or out.
  void _toggleSelected(String filePath) => setState(() => _selection.toggle(filePath));

  List<Comic> _selectedComics() =>
      [...?ref.read(comicsStreamProvider).value?.where((c) => _selection.contains(c.filePath))];

  /// Python _on_bulk_mark_read / _unread; then select mode ends.
  Future<void> _bulkMarkRead(bool read) async {
    final db = ref.read(databaseProvider);
    for (final comic in _selectedComics()) {
      await (read ? db.markRead(comic) : db.markUnread(comic));
    }
    if (mounted) _setSelecting(false);
  }

  /// Python _on_bulk_delete: asks; then select mode ends, the files go,
  /// and the library is scanned again.
  Future<void> _bulkDelete() async {
    final paths = _selection.items.toList();
    if (paths.isEmpty) return;
    final n = paths.length;
    final confirmed = await confirmDialog(
      context,
      colors: ref.read(themeProvider).colors,
      title: context.l10n.libraryBulkDelete,
      message: context.l10n.libraryBulkDeleteMessage(n),
      confirmLabel: context.l10n.commonYes,
      cancelLabel: context.l10n.commonNo,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    _setSelecting(false);
    await _deleteComics(paths);
    _scan();
  }

  /// Deletes the comics [ids] from the library's folder and the library
  /// (a file that won't delete is logged; its row goes all the same).
  Future<void> _deleteComics(Iterable<String> ids) async {
    final store = ref.read(libraryStoreProvider);
    final db = ref.read(databaseProvider);
    for (final id in ids) {
      try {
        await store.delete(id);
      } catch (e) {
        debugPrint('Failed to delete file: $id ($e)');
      }
      await db.deleteComic(id);
    }
  }

  /// TV mode's empty library: comics come from the catalogs or from another
  /// device, by the header's button (its icon in the text).
  Widget _tvEmptyHint(Map<String, Color> colors) => IconInText(
      key: const ValueKey('library-empty-tv-hint'),
      text: context.l10n.libraryEmptyTvHint(kIconMark),
      icon: kTvPageIcon,
      colors: colors);

  /// Whether the library is still the app's private folder, with another
  /// to choose: the empty library then offers to choose one.
  bool _inAppStorage(SettingsState settings) =>
      ref.read(folderPickerProvider) && settings.libraryDir == ref.read(appStorageLibraryDirProvider);

  /// The Folders view's folder: the one gone into, or the root once that
  /// is gone (deleted, or another library).
  String _effectiveDir() =>
      ref.read(libraryFoldersProvider).contains(_currentDir) ? _currentDir : '';

  /// [dir]'s folders (relative paths), by name.
  List<String> _foldersIn(String dir) =>
      [for (final f in ref.read(libraryFoldersProvider)) if (parentOf(f) == dir) f]
        ..sort((a, b) => p.posix.basename(a).toLowerCase().compareTo(p.posix.basename(b).toLowerCase()));

  /// The groups in order: by name in the sort's direction, Miscellaneous
  /// last.
  List<MapEntry<String, List<Comic>>> _sortedGroups(List<Comic> sorted, SettingsState settings) =>
      _groupComics(sorted, settings.groupBy, settings.libraryDir, settings.showMiscGroup).entries.toList()
        ..sort((a, b) {
          if (a.key == kMiscGroup) return 1;
          if (b.key == kMiscGroup) return -1;
          return (_sortAscending ? 1 : -1) * a.key.toLowerCase().compareTo(b.key.toLowerCase());
        });

  /// The library as shown (Python: the stack's views): Folders and Grid
  /// one grid; Grouped a section per group, Miscellaneous a grid and the
  /// rest carousels.
  List<_Shelf> _shelves(List<Comic> sorted, SettingsState settings) {
    if (settings.viewMode == kViewModeFile) {
      final dir = _effectiveDir();
      final store = ref.read(libraryStoreProvider);
      return [
        _Shelf([..._foldersIn(dir), ...sorted.where((c) => parentOf(store.relPathOf(c.filePath)) == dir)], grid: true),
      ];
    }
    if (settings.viewMode == kViewModeGrid) return [_Shelf(sorted, grid: true)];
    return [
      for (final e in _sortedGroups(sorted, settings))
        _Shelf(e.value, grid: e.key == kMiscGroup, collapsed: _collapsedSections[e.key] ?? false),
    ];
  }

  /// The shelves now, for the keys.
  List<_Shelf> _currentShelves() =>
      _shelves(_sortComics(ref.read(comicsStreamProvider).value ?? const []), ref.read(settingsProvider));

  Object? _shelfItem(CardSpot spot) {
    final shelves = _currentShelves();
    if (spot.section >= shelves.length) return null;
    final items = shelves[spot.section].items;
    return spot.index < items.length ? items[spot.index] : null;
  }

  /// A one-grid layout (Folders, All Comics): the catalog's grid, or in
  /// Lists its list of rows.
  Widget _grid(int count, SettingsState settings, Widget Function(int index) card) {
    if (_lists(settings)) {
      return ListView.builder(
        key: _cursor.viewportKey,
        controller: _scroll,
        padding: navListPadding,
        itemExtent: UIConstants.s(kBookRowHeight),
        itemCount: count,
        itemBuilder: (context, index) => card(index),
      );
    }
    final metrics = libraryCardMetrics(settings);
    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        key: _cursor.viewportKey,
        controller: _scroll,
        physics: const CardSizeScrollPhysics(),
        padding: cardGridPadding,
        gridDelegate: cardGridDelegate(cardColumns(constraints.maxWidth, metrics), metrics),
        itemCount: count,
        itemBuilder: (context, index) => Center(child: card(index)),
      ),
    );
  }

  /// The shelves as the keyboard cursor sees them (collapsed ones empty);
  /// grouped, their headers are stops.
  List<CardSectionShape> _cursorShapes() {
    final settings = ref.read(settingsProvider);
    final width = _cursor.viewportKey.currentContext?.size?.width ?? 0;
    final columns = cardColumns(width, libraryCardMetrics(settings));
    final header = settings.viewMode == kViewModeGroup;
    // Lists: every section a one-column grid.
    final lists = _lists(settings);
    return [
      for (final shelf in _currentShelves())
        if (shelf.collapsed)
          CardSectionShape.grid(0, columns, header: header)
        else if (lists)
          CardSectionShape.grid(shelf.items.length, 1, header: header)
        else if (shelf.grid)
          CardSectionShape.grid(shelf.items.length, columns, header: header)
        else
          CardSectionShape.ribbon(shelf.items.length, header: header),
    ];
  }

  /// Select (Enter) on group [section]'s header: collapse or expand it.
  void _toggleGroup(int section) {
    final settings = ref.read(settingsProvider);
    if (settings.viewMode != kViewModeGroup) return;
    final groups = _sortedGroups(_sortComics(ref.read(comicsStreamProvider).value ?? const []), settings);
    if (section >= groups.length) return;
    final name = groups[section].key;
    setState(() => _collapsedSections[name] = !(_collapsedSections[name] ?? false));
  }

  void _openFolder(String path) {
    _cursor.clear();
    setState(() => _currentDir = path);
    _focusNode.requestFocus();
  }

  /// [comic]'s details page, or with Skip book details screen on, the
  /// reader (reading on through [shelf]; leaving it comes back here).
  void _openComic(Comic comic, List<Comic> shelf) {
    final settings = ref.read(settingsProvider);
    if (!settings.librarySkipDetail) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => ComicDetailView(localComic: comic, localShelf: shelf)));
      return;
    }
    final db = ref.read(databaseProvider);
    final store = ref.read(libraryStoreProvider);
    final focus = LabelFocus.parse(settings.labelFocus);
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
      builder: (_) => ReaderScreen(
        book: LocalReaderBook(comic, db, store, labelFocus: focus),
        shelf: localReaderShelf(shelf, db, store, labelFocus: focus),
        shelfIndex: shelf.indexOf(comic),
      ),
    ));
  }

  /// Enter on the cursor's card: into a folder, or a comic's page.
  void _openSpot(CardSpot spot) {
    switch (_shelfItem(spot)) {
      case final String folder:
        _openFolder(folder);
      case final Comic comic:
        _openComic(comic, _currentShelves()[spot.section].comics);
    }
  }

  /// Menu or Shift+F10: the cursor's comic's quick details.
  void _menuSpot(CardSpot spot) {
    final rect = _cursor.rectOf(spot);
    if (_shelfItem(spot) case final Comic comic when rect != null) {
      final row = _lists(ref.read(settingsProvider));
      final target = row ? bookRowPopoverTarget(_cursor.contextOf(spot), rect, null) : rect;
      _showComicMenu(comic, target, _currentShelves()[spot.section].comics, row: row);
    }
  }

  /// Python's view keys: P layout, G grouping, T labels, Z card size;
  /// in Grouped \ all groups and [ the active one.
  late final Map<LogicalKeyboardKey, ViewKeyAction> _viewKeys = {
    LogicalKeyboardKey.keyP: (_) => _cycle(kLibraryLayouts, ref.read(settingsProvider).viewMode, ref.read(settingsProvider.notifier).setViewMode),
    LogicalKeyboardKey.keyG: (_) => _cycle(kLibraryGroupings, ref.read(settingsProvider).groupBy, ref.read(settingsProvider.notifier).setGroupBy),
    LogicalKeyboardKey.keyT: (_) => toggleCardLabels(ref),
    LogicalKeyboardKey.keyZ: (_) => stepCardScale(ref, 1),
    LogicalKeyboardKey.backslash: (_) => _toggleAllGroups(),
    LogicalKeyboardKey.bracketLeft: (section) {
      if (section == null || ref.read(settingsProvider).viewMode != kViewModeGroup) return;
      final groups = _sortedGroups(_sortComics(ref.read(comicsStreamProvider).value ?? const []), ref.read(settingsProvider));
      if (section >= groups.length) return;
      final name = groups[section].key;
      setState(() => _collapsedSections[name] = !(_collapsedSections[name] ?? false));
    },
  };

  /// The value after [current] in [values], round again.
  void _cycle(List<String> values, String current, void Function(String) set) {
    _cursor.clear();
    set(values[(values.indexOf(current) + 1) % values.length]);
  }

  /// Python toggle_all_sections: by the first group's state, all expanded
  /// or all collapsed.
  void _toggleAllGroups() {
    final settings = ref.read(settingsProvider);
    if (settings.viewMode != kViewModeGroup) return;
    final groups = _sortedGroups(_sortComics(ref.read(comicsStreamProvider).value ?? const []), settings);
    if (groups.isEmpty) return;
    final collapse = !(_collapsedSections[groups.first.key] ?? false);
    setState(() {
      for (final g in groups) {
        _collapsedSections[g.key] = collapse;
      }
    });
  }

  Map<String, List<Comic>> _groupComics(List<Comic> comicsList, String groupBy, String libraryDir, bool showMiscGroup) {
    final Map<String, List<Comic>> groups = {};
    for (final comic in comicsList) {
      String groupKey;
      if (groupBy == kGroupBySeries) {
        groupKey = (comic.series == null || comic.series!.trim().isEmpty)
            ? kFallbackSeries
            : comic.series!.trim();
      } else if (groupBy == kGroupByPublisher) {
        groupKey = (comic.publisher == null || comic.publisher!.trim().isEmpty)
            ? kFallbackPublisher
            : comic.publisher!.trim();
      } else if (groupBy == kGroupByWriter) {
        groupKey = (comic.writer == null || comic.writer!.trim().isEmpty)
            ? kFallbackWriter
            : comic.writer!.trim();
      } else if (groupBy == kGroupByArtist) {
        groupKey = (comic.penciller == null || comic.penciller!.trim().isEmpty)
            ? kFallbackArtist
            : comic.penciller!.trim();
      } else {
        groupKey = '';
      }
      groups.putIfAbsent(groupKey, () => []).add(comic);
    }

    if (showMiscGroup && groupBy != '') {
      final miscGroup = <Comic>[];
      final keysToRemove = <String>[];
      
      for (final entry in groups.entries) {
        if (entry.key == kFallbackSeries || entry.key == kFallbackPublisher || entry.key == kFallbackWriter || entry.key == kFallbackArtist || entry.key.isEmpty || entry.value.length == 1) {
          miscGroup.addAll(entry.value);
          keysToRemove.add(entry.key);
        }
      }
      
      if (miscGroup.isNotEmpty) {
        for (final key in keysToRemove) {
          groups.remove(key);
        }
        groups[kMiscGroup] = miscGroup;
      }
    }

    for (final entry in groups.entries) {
      if (groupBy == kGroupBySeries && entry.key != kMiscGroup) {
        entry.value.sort(_compareComicsInSeries);
      } else {
        entry.value.sort(_compareComicsGeneric);
      }
    }
    return groups;
  }

  int _compareComicsInSeries(Comic a, Comic b) {
    final volA = double.tryParse(a.volume ?? '') ?? 0.0;
    final volB = double.tryParse(b.volume ?? '') ?? 0.0;
    if (volA != volB) {
      return volA.compareTo(volB);
    }
    final issueA = double.tryParse(a.issue ?? '') ?? 0.0;
    final issueB = double.tryParse(b.issue ?? '') ?? 0.0;
    if (issueA != issueB) {
      return issueA.compareTo(issueB);
    }
    final titleA = a.title ?? '';
    final titleB = b.title ?? '';
    return titleA.toLowerCase().compareTo(titleB.toLowerCase());
  }

  int _compareComicsGeneric(Comic a, Comic b) {
    final store = ref.read(libraryStoreProvider);
    final titleA = a.title ?? store.stemOf(a.filePath);
    final titleB = b.title ?? store.stemOf(b.filePath);
    return titleA.toLowerCase().compareTo(titleB.toLowerCase());
  }
}

/// The group of comics that fit no other (Python's Miscellaneous): its key
/// among the groups, never shown (libraryMiscGroup names it).
const String kMiscGroup = 'Miscellaneous';

/// A group's name as shown: Miscellaneous and the groups lacking the field
/// grouped by (Standalone, Unknown Publisher...) in the language, any other
/// as it is.
String libraryGroupName(AppLocalizations l, String group) => switch (group) {
      kMiscGroup => l.libraryMiscGroup,
      kFallbackSeries => l.libraryNoSeries,
      kFallbackPublisher => l.libraryUnknownPublisher,
      kFallbackWriter => l.libraryUnknownWriter,
      kFallbackArtist => l.libraryUnknownArtist,
      _ => group,
    };

/// A library section's header (Python _rebuild_grouped_view): a series
/// with the whole-numbered issues it holds ("Saga 1-5,7"), Miscellaneous
/// with its count ("12 Miscellaneous"), any other group by its name.
/// Sections stay keyed by group name, so one keeps its collapsed state as
/// issues come and go (Python keys by the title shown).
String librarySectionTitle(AppLocalizations l, String group, List<Comic> comics, String groupBy) {
  if (group == kMiscGroup) return l.libraryMiscGroupCount(comics.length);
  final name = libraryGroupName(l, group);
  if (groupBy != kGroupBySeries) return name;
  final ranges = formatRanges(comics.map((c) => wholeIssueNumber(c.issue)).nonNulls);
  return ranges.isEmpty ? name : '$name $ranges';
}

/// The library's view, as its top bar says it: files, a grid, or grouped
/// by what ([groupBy]).
String libraryViewLabel(AppLocalizations l, String viewMode, String groupBy) => switch (viewMode) {
      kViewModeFile => l.libraryViewFiles,
      kViewModeGroup => switch (groupBy) {
          kGroupByPublisher => l.libraryViewByPublisher,
          kGroupByWriter => l.libraryViewByWriter,
          kGroupByArtist => l.libraryViewByArtist,
          _ => l.libraryViewBySeries,
        },
      _ => l.libraryViewGrid,
    };

/// What a scan is doing, as the scan dialog says it.
String scanPhaseText(AppLocalizations l, ScanState state) => switch (state.phase) {
      ScanPhase.starting => l.libraryScanStarting,
      ScanPhase.discovering => l.libraryScanDiscovering,
      ScanPhase.updating => l.libraryScanUpdated(state.current, state.total),
      ScanPhase.done => '',
    };

/// The library list's padding.
const double kLibraryListPadding = 16;

/// The library's cards: the catalog's, with Python's progress strip
/// (LibraryCardDelegate reserves it).
CardMetrics libraryCardMetrics(SettingsState settings) =>
    CardMetrics.of(settings.cardScale, showLabels: settings.showLabels, reserveProgress: true);

/// How far into [comic] the reader is (Python: current page / pages, once
/// begun).
double readingProgress(Comic comic) {
  final pages = comic.pageCount ?? 0;
  return pages > 0 && comic.currentPage > 0 ? comic.currentPage / pages : 0;
}

/// Read (Python dim_cover): on its last page, or past it.
bool isFinished(Comic comic) {
  final pages = comic.pageCount ?? 0;
  return pages > 0 && comic.currentPage >= pages - 1;
}

/// Python cycle_display_mode (P): Folders, Grouped, Grid.
const List<String> kLibraryLayouts = [kViewModeFile, kViewModeGroup, kViewModeGrid];

/// Python cycle_group_by (G).
const List<String> kLibraryGroupings = [kGroupBySeries, kGroupByPublisher, kGroupByWriter, kGroupByArtist];

/// A section of the library: its folders and comics, as a grid or a
/// carousel, maybe collapsed.
class _Shelf {
  final List<Object> items;
  final bool grid;
  final bool collapsed;

  _Shelf(this.items, {required this.grid, this.collapsed = false});

  /// Its comics (a comic's page pages through these).
  List<Comic> get comics => items.whereType<Comic>().toList();
}
