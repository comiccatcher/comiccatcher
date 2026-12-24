import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/local/local_covers.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../components/book_card.dart';
import '../components/card_grid.dart';
import '../feed/cover_image.dart' show FileCoverImage;
import '../components/grouped_section.dart';
import '../components/mini_detail_popover.dart';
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
import '../components/selection_bar.dart';
import '../components/tab_navigator.dart';
import '../window_title.dart' show kLibrarySection;
import '../feed/card_cursor_controller.dart';
import '../feed/card_keyboard.dart';
import '../feed/view_options.dart';
import '../components/downloads_button.dart';
import '../../core/metadata/formatting.dart' show formatRanges, wholeIssueNumber;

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

  @override
  void dispose() {
    _focusNode.dispose();
    _cursor.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Python LocalLibraryView get_help_popover_*.
  @override
  Widget build(BuildContext context) => ViewHelp(
        title: 'Library Controls',
        sections: cardKeysHelp(
          layout: 'Cycle layout (Folders, Grouped, Grid)',
          bulk: 'Perform bulk action (Delete)',
          followLink: false,
          extra: const [
            ('G', 'Cycle grouping mode (Series, Publisher, Writer, Artist)'),
            ('R', 'Mark selection as read'),
            ('U', 'Mark selection as unread'),
            ('Esc', 'Leave selection, or go up a folder'),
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
    final comicsAsync = ref.watch(comicsStreamProvider);
    final scanState = ref.watch(scanStateProvider);
    final docsDirAsync = ref.watch(appDocumentsDirProvider);
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    final settings = ref.watch(settingsProvider);
    ref.watch(libraryFoldersProvider);
    ref.watch(appStorageLibraryDirProvider);

    double s(double val) => UIConstants.s(val);

    return CardKeyboard(
          focusNode: _focusNode,
          cursor: _cursor,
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
          ),
          child: Scaffold(
            backgroundColor: colors['bg_main'],
            appBar: AppBar(
        leading: (settings.viewMode == kViewModeFile && _effectiveDir().isNotEmpty
                ? IconButton(
                    icon: AppIcon('back', size: headerIconSize(context, 24.0)),
                    onPressed: () => _goUp(_effectiveDir()),
                  )
                : null),
        title: Text(
          'Library',
          style: TextStyle(
            fontSize: headerTitleSize(context),
            fontWeight: FontWeight.bold,
            color: colors['content_primary'],
          ),
        ),
        actions: [
          const DownloadsButton(),
          if (foldHeaderActions(context)) ...[
            HeaderOverflowMenu(
              items: (_) => [
                MenuItemButton(
                  leadingIcon: _selection.on ? Icon(Icons.check, size: s(18.0)) : AppIcon('select', size: s(18.0)),
                  onPressed: () => _setSelecting(!_selection.on),
                  child: Text(kSelectModeLabel, style: TextStyle(fontSize: s(14.0))),
                ),
                MenuItemButton(
                  leadingIcon: AppIcon('refresh', size: s(18.0)),
                  onPressed: scanState.isScanning ? null : _scan,
                  child: Text('Scan Library', style: TextStyle(fontSize: s(14.0))),
                ),
                const Divider(),
                ..._viewPreferenceItems(settings, colors),
              ],
            ),
          ] else ...[
            // Python btn_select: checkable.
            IconButton(
              tooltip: kSelectModeLabel,
              isSelected: _selection.on,
              icon: AppIcon('select', size: headerIconSize(context, 24.0), color: colors['content_primary']),
              selectedIcon: AppIcon('select', size: headerIconSize(context, 24.0), color: colors['brand_primary']),
              onPressed: () => _setSelecting(!_selection.on),
            ),

            MenuAnchor(
              builder: (context, controller, child) => IconButton(
                icon: Icon(Icons.tune, size: s(24.0)),
                tooltip: 'View Preferences',
                onPressed: () {
                  if (controller.isOpen) controller.close();
                  else controller.open();
                },
              ),
              menuChildren: _viewPreferenceItems(settings, colors),
            ),
            IconButton(
              icon: AppIcon('refresh', size: headerIconSize(context, 24.0), color: colors['brand_primary']),
              onPressed: scanState.isScanning ? null : _scan,
              tooltip: 'Scan Library',
            ),
          ],
        ],
      ),
      body: Column(children: [
        if (_selection.on)
          SelectionBar(
            count: _selection.count,
            colors: colors,
            onCancel: () => _setSelecting(false),
            actions: [
              SelectionBarAction(label: 'Mark Read', iconName: 'action_read', onPressed: () => _bulkMarkRead(true)),
              SelectionBarAction(label: 'Mark Unread', iconName: 'action_unread', onPressed: () => _bulkMarkRead(false)),
              SelectionBarAction(label: 'Delete Selected', iconName: 'action_delete', onPressed: _bulkDelete),
            ],
          ),
        Expanded(child: Stack(
        children: [
          comicsAsync.when(
            data: (rawComicsList) {
              if (rawComicsList.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        getIconData('library'),
                        size: s(64.0),
                        color: colors['content_secondary'],
                      ),
                      SizedBox(height: s(16.0)),
                      Text(
                        'Your library is empty',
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
                            kChooseFolderHint,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: s(14.0), color: colors['content_secondary']),
                          ),
                        ),
                        SizedBox(height: s(16.0)),
                        OutlinedButton(
                          onPressed: () => changeLibraryFolder(context, ref, pickFolder),
                          child: Text(kChooseFolderLabel, style: TextStyle(color: colors['content_primary'])),
                        ),
                      ] else ...[
                      SizedBox(height: s(8.0)),
                      Text(
                        'Tap the scan icon above to search your library directory.',
                        style: TextStyle(
                          fontSize: s(14.0),
                          color: colors['content_secondary'],
                        ),
                      ),
                      SizedBox(height: s(8.0)),
                      Text(
                        'Directory: ${ref.read(libraryStoreProvider).displayRoot}',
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
              final docsDir = docsDirAsync.value;
              Widget card(int section, int index) =>
                  _card((section: section, index: index), shelves[section], settings, colors, docsDir);

              if (settings.viewMode == kViewModeFile) {
                final items = shelves.single.items;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(s(12.0)),
                      child: Text('> ${ref.read(libraryStoreProvider).displayPathOf(_effectiveDir())}', style: TextStyle(color: colors['content_secondary'], fontWeight: FontWeight.bold, fontSize: s(14.0))),
                    ),
                    Expanded(
                      child: items.isEmpty
                          ? Center(child: Text('This folder is empty', style: TextStyle(color: colors['content_secondary'])))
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
                      title: librarySectionTitle(groupName, groupComics, settings.groupBy),
                      metrics: libraryCardMetrics(settings),
                      initialCollapsed: isCollapsed,
                      onToggleCollapsed: (val) {
                        _collapsedSections[groupName] = val;
                      },
                      itemCount: groupComics.length,
                      initialGridView: groupName == kMiscGroup,
                      contextMenuItems: [
                        MenuItemButton(
                          child: Text('Mark Group as Read', style: TextStyle(fontSize: s(14.0))),
                          onPressed: () async {
                            final db = ref.read(databaseProvider);
                            for (final comic in groupComics) {
                              await db.markRead(comic);
                            }
                          },
                        ),
                        MenuItemButton(
                          child: Text('Mark Group as Unread', style: TextStyle(fontSize: s(14.0))),
                          onPressed: () async {
                            final db = ref.read(databaseProvider);
                            for (final comic in groupComics) {
                              await db.markUnread(comic);
                            }
                          },
                        ),
                        MenuItemButton(
                          child: Text('Expand All', style: TextStyle(fontSize: s(14.0))),
                          onPressed: () {
                            setState(() {
                              for (final entry in sortedEntries) {
                                _collapsedSections[entry.key] = false;
                              }
                            });
                          },
                        ),
                        MenuItemButton(
                          child: Text('Collapse All', style: TextStyle(fontSize: s(14.0))),
                          onPressed: () {
                            setState(() {
                              for (final entry in sortedEntries) {
                                _collapsedSections[entry.key] = true;
                              }
                            });
                          },
                        ),
                        MenuItemButton(
                          child: Text('Delete Group', style: TextStyle(color: colors['status_danger'], fontSize: s(14.0))),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Confirm Deletion'),
                                content: Text('Delete all comics in "$groupName"? This will remove the files permanently.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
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
                'Error loading library: $err',
                style: TextStyle(color: colors['status_danger']),
              ),
            ),
          ),
          if (scanState.isScanning)
            _buildScanOverlay(context, scanState, s, colors),
        ],
      )),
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
                      'Scanning Library...',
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
                        '${state.current} / ${state.total}',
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
                      state.message,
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
  Widget _card(CardSpot spot, _Shelf shelf, SettingsState settings, Map<String, Color> colors, String? docsDir) {
    final item = shelf.items[spot.index];
    return CardCursorTarget(
      cursor: _cursor,
      spot: spot,
      builder: (context, atCursor) => item is Comic
          ? _buildComicCard(context, item, docsDir, colors, settings, shelf.comics, atCursor)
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
    final labels = Comicbox.generateComicLabels(meta, labelFocus);
    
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

  Widget _buildComicCard(
    BuildContext context,
    Comic comic,
    String? docsDir,
    Map<String, Color> colors,
    SettingsState settings,
    // The list the card is shown in (Python context_paths).
    List<Comic> shelf,
    bool atCursor,
  ) {
    File? coverFile;
    if (docsDir != null) {
      final file = File(localCoverPath(docsDir, comic.filePath));
      if (file.existsSync()) coverFile = file;
    }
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
                  file: coverFile!,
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
  /// ([target], a global rect).
  Future<void> _showComicMenu(Comic comic, Rect target, List<Comic> shelf) async {
    final bytes = await ref.read(comicSizeProvider(comic.filePath).future) ?? 0;
    if (!mounted) return;
    final colors = ref.read(themeProvider).colors;
    final (labelTitle, subtitle) = _labelsOf(comic, ref.read(settingsProvider));
    final targetOffset = target.topLeft;
    final targetSize = target.size;
      final List<String> credits = [];
      if (comic.writer != null && comic.writer!.isNotEmpty) credits.add('Writer: ${comic.writer}');
      if (comic.penciller != null && comic.penciller!.isNotEmpty) credits.add('Penciller: ${comic.penciller}');
      if (comic.inker != null && comic.inker!.isNotEmpty) credits.add('Inker: ${comic.inker}');
      if (comic.colorist != null && comic.colorist!.isNotEmpty) credits.add('Colorist: ${comic.colorist}');
      if (comic.letterer != null && comic.letterer!.isNotEmpty) credits.add('Letterer: ${comic.letterer}');
      if (comic.editor != null && comic.editor!.isNotEmpty) credits.add('Editor: ${comic.editor}');

      final String published = [
        if (comic.month != null && comic.month!.isNotEmpty) comic.month,
        if (comic.year != null && comic.year!.isNotEmpty) comic.year,
      ].join(' ');
      
      final String seriesText = [
        if (comic.series != null && comic.series!.isNotEmpty) comic.series,
        if (comic.issue != null && comic.issue!.isNotEmpty) '#${comic.issue}',
      ].join(' ');

      showMiniDetailPopover(
        context: context,
        colors: colors,
        targetOffset: targetOffset,
        targetSize: targetSize,
        showCover: false, // The python app doesn't show covers in the grid/browser popovers
        title: labelTitle,
        subtitle: subtitle.isEmpty ? null : subtitle,
        series: seriesText,
        credits: credits,
        publisher: comic.publisher,
        published: published.isEmpty ? null : published,
        pages: comic.pageCount,
        bytes: bytes,
        description: comic.summary ?? 'No description available.',
        webUrl: comic.web,
        actions: [
          PopoverAction(
            iconName: 'eye',
            tooltip: 'Details',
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
            tooltip: 'Select',
            onPressed: () => setState(() => _selection.add(comic.filePath)),
          ),
          PopoverAction(
            iconName: 'action_read',
            tooltip: 'Mark Read',
            onPressed: () => ref.read(databaseProvider).markRead(comic),
          ),
          PopoverAction(
            iconName: 'action_unread',
            tooltip: 'Mark Unread',
            onPressed: () => ref.read(databaseProvider).markUnread(comic),
          ),
          PopoverAction(
            iconName: 'action_delete',
            tooltip: 'Delete',
            onPressed: () async {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: colors['bg_header'],
                  title: Text('Delete Comic', style: TextStyle(color: colors['content_primary'])),
                  content: Text('Are you sure you want to delete ${comic.title ?? 'this comic'} from disk and library?', style: TextStyle(color: colors['content_primary'])),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel', style: TextStyle(color: colors['content_secondary'])),
                    ),
                    TextButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _deleteComics([comic.filePath]);
                      },
                      child: const Text('Delete', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      );
  }

  List<Comic> _sortComics(List<Comic> list) {
    final store = ref.read(libraryStoreProvider);
    final sorted = List<Comic>.from(list);
    sorted.sort((a, b) {
      int cmp = 0;
      if (_sortBy == kSortAddedDate) {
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
        cmp = titleA.toLowerCase().compareTo(titleB.toLowerCase());
      }
      return _sortAscending ? cmp : -cmp;
    });
    return sorted;
  }

  /// The view preferences (the tune menu; on a phone, in the "more" menu).
  List<Widget> _viewPreferenceItems(SettingsState settings, Map<String, Color> colors) {
    double s(double val) => UIConstants.s(val);
    return [
      MenuItemButton(
        leadingIcon: settings.showLabels ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
        onPressed: () => ref.read(settingsProvider.notifier).setShowLabels(!settings.showLabels),
        child: Text('Show Labels', style: TextStyle(fontSize: s(14.0))),
      ),
      MenuItemButton(
        leadingIcon: settings.showMiscGroup ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
        onPressed: settings.viewMode == kViewModeGroup ? () => ref.read(settingsProvider.notifier).setShowMiscGroup(!settings.showMiscGroup) : null,
        child: Text('Misc Grouping', style: TextStyle(fontSize: s(14.0))),
      ),
      SubmenuButton(
        menuChildren: [
          MenuItemButton(
            leadingIcon: settings.viewMode == kViewModeFile ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: () => ref.read(settingsProvider.notifier).setViewMode(kViewModeFile),
            child: Text('File Mode', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: settings.viewMode == kViewModeGrid ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: () => ref.read(settingsProvider.notifier).setViewMode(kViewModeGrid),
            child: Text('Grid Mode', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: settings.viewMode == kViewModeGroup ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: () => ref.read(settingsProvider.notifier).setViewMode(kViewModeGroup),
            child: Text('Group Mode', style: TextStyle(fontSize: s(14.0))),
          ),
        ],
        child: Text('View Mode', style: TextStyle(fontSize: s(14.0))),
      ),
      SubmenuButton(
        menuChildren: [
          MenuItemButton(
            leadingIcon: settings.cardSize == kCardSizeSmall ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: () => ref.read(settingsProvider.notifier).setCardSize(kCardSizeSmall),
            child: Text('Small', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: settings.cardSize == kCardSizeMedium ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: () => ref.read(settingsProvider.notifier).setCardSize(kCardSizeMedium),
            child: Text('Medium', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: settings.cardSize == kCardSizeLarge ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: () => ref.read(settingsProvider.notifier).setCardSize(kCardSizeLarge),
            child: Text('Large', style: TextStyle(fontSize: s(14.0))),
          ),
        ],
        child: Text('Card Size', style: TextStyle(fontSize: s(14.0))),
      ),
      SubmenuButton(
        menuChildren: [
          MenuItemButton(
            leadingIcon: settings.groupBy == kGroupBySeries ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: settings.viewMode == kViewModeGroup ? () => ref.read(settingsProvider.notifier).setGroupBy(kGroupBySeries) : null,
            child: Text('Series', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: settings.groupBy == kGroupByPublisher ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: settings.viewMode == kViewModeGroup ? () => ref.read(settingsProvider.notifier).setGroupBy(kGroupByPublisher) : null,
            child: Text('Publisher', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: settings.groupBy == kGroupByWriter ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: settings.viewMode == kViewModeGroup ? () => ref.read(settingsProvider.notifier).setGroupBy(kGroupByWriter) : null,
            child: Text('Writer', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: settings.groupBy == kGroupByArtist ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: settings.viewMode == kViewModeGroup ? () => ref.read(settingsProvider.notifier).setGroupBy(kGroupByArtist) : null,
            child: Text('Artist', style: TextStyle(fontSize: s(14.0))),
          ),
        ],
        child: Text('Group By', style: TextStyle(fontSize: s(14.0))),
      ),
      SubmenuButton(
        menuChildren: [
          MenuItemButton(
            leadingIcon: settings.labelFocus == 'series' ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: () => ref.read(settingsProvider.notifier).setLabelFocus('series'),
            child: Text('Series', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: settings.labelFocus == 'title' ? Icon(Icons.check, size: s(18.0)) : SizedBox(width: s(18.0)),
            onPressed: () => ref.read(settingsProvider.notifier).setLabelFocus('title'),
            child: Text('Title', style: TextStyle(fontSize: s(14.0))),
          ),
        ],
        child: Text('Label Focus', style: TextStyle(fontSize: s(14.0))),
      ),

      SubmenuButton(
        menuChildren: [
          MenuItemButton(
            leadingIcon: SizedBox(
              width: s(24.0),
              child: _sortBy == kSortAlpha ? Icon(Icons.check, size: s(16.0), color: colors['brand_primary']) : null,
            ),
            onPressed: () => ref.read(settingsProvider.notifier).setLibrarySortOrder(kSortAlpha),
            child: Text('Title', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: SizedBox(
              width: s(24.0),
              child: _sortBy == kSortAddedDate ? Icon(Icons.check, size: s(16.0), color: colors['brand_primary']) : null,
            ),
            onPressed: () => ref.read(settingsProvider.notifier).setLibrarySortOrder(kSortAddedDate),
            child: Text('Date Added', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: SizedBox(
              width: s(24.0),
              child: _sortBy == kSortPubDate ? Icon(Icons.check, size: s(16.0), color: colors['brand_primary']) : null,
            ),
            onPressed: () => ref.read(settingsProvider.notifier).setLibrarySortOrder(kSortPubDate),
            child: Text('Publication Date', style: TextStyle(fontSize: s(14.0))),
          ),
        ],
        child: Text('Sort By', style: TextStyle(fontSize: s(14.0))),
      ),
      SubmenuButton(
        menuChildren: [
          MenuItemButton(
            leadingIcon: SizedBox(
              width: s(24.0),
              child: _sortAscending ? Icon(Icons.check, size: s(16.0), color: colors['brand_primary']) : null,
            ),
            onPressed: () => ref.read(settingsProvider.notifier).setLibrarySortAscending(true),
            child: Text('Ascending', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: SizedBox(
              width: s(24.0),
              child: !_sortAscending ? Icon(Icons.check, size: s(16.0), color: colors['brand_primary']) : null,
            ),
            onPressed: () => ref.read(settingsProvider.notifier).setLibrarySortAscending(false),
            child: Text('Descending', style: TextStyle(fontSize: s(14.0))),
          ),
        ],
        child: Text('Sort Direction', style: TextStyle(fontSize: s(14.0))),
      ),
    ];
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Bulk Delete'),
        content: Text('Are you sure you want to permanently delete $n comic${n == 1 ? '' : 's'}?\n'
            'This action cannot be undone and will delete the files from your disk.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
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

  /// Whether the library is still the app's private folder, with another
  /// to choose: the empty library then offers to choose one.
  bool _inAppStorage(SettingsState settings) =>
      canPickFolder && settings.libraryDir == ref.read(appStorageLibraryDirProvider);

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

  /// A one-grid layout (Folders, Grid): the catalog's grid.
  Widget _grid(int count, SettingsState settings, Widget Function(int index) card) {
    final metrics = libraryCardMetrics(settings);
    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        key: _cursor.viewportKey,
        controller: _scroll,
        padding: cardGridPadding,
        gridDelegate: cardGridDelegate(cardColumns(constraints.maxWidth, metrics), metrics),
        itemCount: count,
        itemBuilder: (context, index) => Center(child: card(index)),
      ),
    );
  }

  /// The shelves as the keyboard cursor sees them (collapsed ones empty).
  List<CardSectionShape> _cursorShapes() {
    final settings = ref.read(settingsProvider);
    final width = _cursor.viewportKey.currentContext?.size?.width ?? 0;
    final columns = cardColumns(width, libraryCardMetrics(settings));
    return [
      for (final shelf in _currentShelves())
        if (shelf.collapsed)
          CardSectionShape.grid(0, columns)
        else if (shelf.grid)
          CardSectionShape.grid(shelf.items.length, columns)
        else
          CardSectionShape.ribbon(shelf.items.length),
    ];
  }

  void _openFolder(String path) {
    _cursor.clear();
    setState(() => _currentDir = path);
    _focusNode.requestFocus();
  }

  void _openComic(Comic comic, List<Comic> shelf) => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ComicDetailView(localComic: comic, localShelf: shelf)),
      );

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
    final target = _cursor.rectOf(spot);
    if (_shelfItem(spot) case final Comic comic when target != null) {
      _showComicMenu(comic, target, _currentShelves()[spot.section].comics);
    }
  }

  /// Python's view keys: P layout, G grouping, T labels, Z card size;
  /// in Grouped \ all groups and [ the active one.
  late final Map<LogicalKeyboardKey, ViewKeyAction> _viewKeys = {
    LogicalKeyboardKey.keyP: (_) => _cycle(kLibraryLayouts, ref.read(settingsProvider).viewMode, ref.read(settingsProvider.notifier).setViewMode),
    LogicalKeyboardKey.keyG: (_) => _cycle(kLibraryGroupings, ref.read(settingsProvider).groupBy, ref.read(settingsProvider.notifier).setGroupBy),
    LogicalKeyboardKey.keyT: (_) => toggleCardLabels(ref),
    LogicalKeyboardKey.keyZ: (_) => cycleCardSize(ref),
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

/// The group of comics that fit no other (Python's Miscellaneous).
const String kMiscGroup = 'Miscellaneous';

/// A library section's header (Python _rebuild_grouped_view): a series
/// with the whole-numbered issues it holds ("Saga 1-5,7"), Miscellaneous
/// with its count ("12 Miscellaneous"), any other group by its name.
/// Sections stay keyed by group name, so one keeps its collapsed state as
/// issues come and go (Python keys by the title shown).
String librarySectionTitle(String group, List<Comic> comics, String groupBy) {
  if (group == kMiscGroup) return '${comics.length} $kMiscGroup';
  if (groupBy != kGroupBySeries) return group;
  final ranges = formatRanges(comics.map((c) => wholeIssueNumber(c.issue)).nonNulls);
  return ranges.isEmpty ? group : '$group $ranges';
}

/// The library list's padding.
const double kLibraryListPadding = 16;

/// The library's cards: the catalog's, with Python's progress strip
/// (LibraryCardDelegate reserves it).
CardMetrics libraryCardMetrics(SettingsState settings) =>
    CardMetrics.of(settings.cardSize, showLabels: settings.showLabels, reserveProgress: true);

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
