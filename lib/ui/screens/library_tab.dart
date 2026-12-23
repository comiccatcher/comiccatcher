import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:drift/drift.dart' show Value;
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/local/local_covers.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../components/comic_card.dart';
import '../components/grouped_section.dart';
import '../components/mini_detail_popover.dart';
import 'comic_detail_view.dart';
import '../../data/local/comicbox.dart';
import '../keys/view_help.dart';
import '../style/header_theme.dart';
import '../components/header_overflow_menu.dart';
import '../style/window_size.dart';

class LibraryTab extends ConsumerStatefulWidget {
  const LibraryTab({super.key});

  @override
  ConsumerState<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends ConsumerState<LibraryTab> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: _navigatorKey,
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => const LibraryScreen(),
        );
      },
    );
  }
}

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  bool _isSelectionMode = false;
  final Set<String> _selectedFilePaths = {};
  String _sortBy = 'title'; // 'title', 'added_date', 'pub_date'
  bool _sortAscending = true;

  String? _currentDirPath;
  final FocusNode _focusNode = FocusNode();
  final Map<String, bool> _collapsedSections = {};

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _showGroupContextMenu(Offset position, String groupName, List<Comic> comics, List<MapEntry<String, List<Comic>>> sortedEntries) {
    final theme = ref.read(themeProvider);
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(position.dx, position.dy, position.dx, position.dy),
      color: theme.colors['bg_main'],
      items: [
        PopupMenuItem(
          value: 'read',
          child: Text('Mark Group as Read', style: TextStyle(color: theme.colors['content_primary'])),
        ),
        PopupMenuItem(
          value: 'unread',
          child: Text('Mark Group as Unread', style: TextStyle(color: theme.colors['content_primary'])),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'expand',
          child: Text('Expand All', style: TextStyle(color: theme.colors['content_primary'])),
        ),
        PopupMenuItem(
          value: 'collapse',
          child: Text('Collapse All', style: TextStyle(color: theme.colors['content_primary'])),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'delete',
          child: Text('Delete Group', style: TextStyle(color: theme.colors['status_danger'])),
        ),
      ],
    ).then((value) async {
      if (value == null) return;
      if (value == 'expand' || value == 'collapse') {
        final isCollapsed = value == 'collapse';
        setState(() {
          for (final entry in sortedEntries) {
            _collapsedSections[entry.key] = isCollapsed;
          }
        });
      } else if (value == 'read' || value == 'unread') {
        final db = ref.read(databaseProvider);
        final now = DateTime.now().millisecondsSinceEpoch.toDouble();
        for (final comic in comics) {
          final targetPage = value == 'read' ? (comic.pageCount ?? 1) : 0;
          await db.updateComicProgress(comic.id, targetPage, now);
        }
      } else if (value == 'delete') {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: theme.colors['bg_main'],
            title: Text('Delete Group', style: TextStyle(color: theme.colors['content_primary'], fontWeight: FontWeight.bold)),
            content: Text('Are you sure you want to delete ${comics.length} files in "$groupName" from disk? This cannot be undone.', style: TextStyle(color: theme.colors['content_primary'])),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: TextStyle(color: theme.colors['content_secondary'])),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: theme.colors['status_danger'], foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirm == true) {
          final db = ref.read(databaseProvider);
          for (final comic in comics) {
            try {
              final file = File(comic.filePath);
              if (file.existsSync()) {
                file.deleteSync();
              }
              await db.deleteComic(comic.filePath);
            } catch (e) {
              debugPrint('Failed to delete file: ${comic.filePath}');
            }
          }
          ref.read(scanStateProvider.notifier).scan();
        }
      }
    });
  }

  /// Python LocalLibraryView get_help_popover_*: the keys handled so far.
  @override
  Widget build(BuildContext context) => ViewHelp(
        title: 'Library Controls',
        sections: const [
          ('VIEW CONTROLS', [('Esc', 'Leave selection, or go up a folder')]),
        ],
        child: _buildView(context),
      );

  Widget _buildView(BuildContext context) {
    final comicsAsync = ref.watch(comicsStreamProvider);
    final scanState = ref.watch(scanStateProvider);
    final docsDirAsync = ref.watch(appDocumentsDirProvider);
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    final settings = ref.watch(settingsProvider);

    double s(double val) => UIConstants.s(val);

    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.escape): const EscapeIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          EscapeIntent: CallbackAction<EscapeIntent>(
            onInvoke: (intent) {
              final rootDir = ref.read(settingsProvider).libraryDir;
              final effectiveDirPath = (_currentDirPath != null && (p.isWithin(rootDir, _currentDirPath!) || _currentDirPath == rootDir)) ? _currentDirPath! : rootDir;
              
              if (_isSelectionMode) {
                setState(() {
                  _isSelectionMode = false;
                  _selectedFilePaths.clear();
                });
                _focusNode.requestFocus();
              } else if (ref.read(settingsProvider).viewMode == kViewModeFile && effectiveDirPath != rootDir) {
                setState(() {
                  _currentDirPath = p.dirname(effectiveDirPath);
                });
                _focusNode.requestFocus();
              }
              return null;
            },
          ),
        },
        child: Focus(
          focusNode: _focusNode,
          autofocus: true,
          child: Scaffold(
            backgroundColor: colors['bg_main'],
            appBar: AppBar(
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _selectedFilePaths.clear();
                    _isSelectionMode = false;
                  });
                },
              )
            : (settings.viewMode == kViewModeFile && (_currentDirPath != null && _currentDirPath != settings.libraryDir)
                ? IconButton(
                    icon: AppIcon('back', size: headerIconSize(context, 24.0)),
                    onPressed: () {
                      setState(() {
                        _currentDirPath = p.dirname(_currentDirPath!);
                      });
                      _focusNode.requestFocus();
                    },
                  )
                : null),
        title: Text(
          _isSelectionMode ? '${_selectedFilePaths.length} Selected' : 'Library',
          style: TextStyle(
            fontSize: headerTitleSize(context),
            fontWeight: FontWeight.bold,
            color: colors['content_primary'],
          ),
        ),
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              icon: const Icon(Icons.select_all),
              tooltip: 'Select All',
              onPressed: () {
                final allComics = comicsAsync.value ?? [];
                setState(() {
                  _selectedFilePaths.addAll(allComics.map((c) => c.filePath));
                });
              },
            ),
                        MenuAnchor(
              builder: (context, controller, child) => IconButton(
                icon: Icon(Icons.more_vert, size: s(24.0)),
                tooltip: 'Bulk Actions',
                onPressed: () {
                  if (controller.isOpen) controller.close();
                  else controller.open();
                },
              ),
              menuChildren: [
                MenuItemButton(
                  onPressed: () => _bulkMarkRead(true),
                  child: Text('Mark Read', style: TextStyle(fontSize: s(14.0))),
                ),
                MenuItemButton(
                  onPressed: () => _bulkMarkRead(false),
                  child: Text('Mark Unread', style: TextStyle(fontSize: s(14.0))),
                ),
                const Divider(),
                MenuItemButton(
                  onPressed: () => _bulkDelete(),
                  child: Text('Delete Selected', style: TextStyle(color: colors['status_danger'], fontSize: s(14.0))),
                ),
              ],
            ),
          ] else if (foldHeaderActions(context)) ...[
            HeaderOverflowMenu(
              items: (_) => [
                MenuItemButton(
                  leadingIcon: Icon(Icons.check_box_outline_blank, size: s(18.0)),
                  onPressed: _enterSelectionMode,
                  child: Text('Select Mode', style: TextStyle(fontSize: s(14.0))),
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
            IconButton(
              icon: Icon(Icons.check_box_outline_blank, size: s(24.0)),
              tooltip: 'Select Mode',
              onPressed: _enterSelectionMode,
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
      body: Stack(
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
                        'Directory: ${settings.libraryDir}',
                        style: TextStyle(
                          fontSize: s(12.0),
                          fontStyle: FontStyle.italic,
                          color: colors['content_secondary'],
                        ),
                      ),
                    ],
                  ),
                );
              }

              final comicsList = _sortComics(rawComicsList);

              if (settings.viewMode == kViewModeFile) {
                final rootDir = settings.libraryDir;
                final effectiveDirPath = (_currentDirPath != null && (p.isWithin(rootDir, _currentDirPath!) || _currentDirPath == rootDir))
                    ? _currentDirPath!
                    : rootDir;

                final dir = Directory(effectiveDirPath);
                List<FileSystemEntity> entries = [];
                if (dir.existsSync()) {
                  entries = dir.listSync().toList();
                }
                
                final folders = entries.whereType<Directory>().where((d) => !p.basename(d.path).startsWith('.')).toList();
                folders.sort((a, b) => p.basename(a.path).toLowerCase().compareTo(p.basename(b.path).toLowerCase()));
                
                final comicsInDir = comicsList.where((c) => p.dirname(c.filePath) == effectiveDirPath).toList();
                final totalItems = folders.length + comicsInDir.length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(s(12.0)),
                      child: Text('> $effectiveDirPath', style: TextStyle(color: colors['content_secondary'], fontWeight: FontWeight.bold, fontSize: s(14.0))),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth = settings.cardSize == kCardSizeSmall ? UIConstants.cardWidthSmall : settings.cardSize == kCardSizeLarge ? UIConstants.cardWidthLarge : UIConstants.cardWidthMedium;
                          final gridSpacing = UIConstants.cardSpacing;
                          final crossAxisCount = (constraints.maxWidth / (cardWidth + gridSpacing)).floor().clamp(1, 10);
                          final rowCount = (totalItems / crossAxisCount).ceil();

                          if (totalItems == 0) {
                            return Center(child: Text('This folder is empty', style: TextStyle(color: colors['content_secondary'])));
                          }

                          return ListView.builder(
                            padding: EdgeInsets.all(s(16.0)),
                            itemCount: rowCount,
                            itemBuilder: (context, rowIndex) {
                              final startIndex = rowIndex * crossAxisCount;
                              final rowItems = <Widget>[];
                              for (var i = 0; i < crossAxisCount; i++) {
                                final itemIndex = startIndex + i;
                                if (itemIndex < totalItems) {
                                  if (itemIndex < folders.length) {
                                    final folder = folders[itemIndex];
                                    rowItems.add(SizedBox(
                                      width: cardWidth,
                                      child: ComicCard(
                                        title: p.basename(folder.path),
                                        isFolder: true,
                                        isDimmed: _isSelectionMode,
                                        onTap: () {
                                          if (_isSelectionMode) return;
                                          setState(() {
                                            _currentDirPath = folder.path;
                                          });
                                          _focusNode.requestFocus();
                                        },
                                      ),
                                    ));
                                  } else {
                                    final comic = comicsInDir[itemIndex - folders.length];
                                    rowItems.add(SizedBox(
                                      width: cardWidth,
                                      child: _buildComicCardWithSelection(
                                        context,
                                        comic,
                                        cardWidth,
                                        docsDirAsync.value,
                                        s,
                                        colors,
                                        settings.showLabels,
                                        settings.labelFocus,
                                        settings.viewMode,
                                        comicsInDir,
                                      ),
                                    ));
                                  }
                                } else {
                                  rowItems.add(SizedBox(width: cardWidth));
                                }
                                if (i < crossAxisCount - 1) {
                                  rowItems.add(SizedBox(width: gridSpacing));
                                }
                              }
                              return Padding(
                                padding: EdgeInsets.only(bottom: gridSpacing),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: rowItems,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              } else if (settings.viewMode == kViewModeGrid) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = settings.cardSize == kCardSizeSmall
                        ? UIConstants.cardWidthSmall
                        : settings.cardSize == kCardSizeLarge
                            ? UIConstants.cardWidthLarge
                            : UIConstants.cardWidthMedium;

                    final gridSpacing = UIConstants.cardSpacing;
                    final crossAxisCount = (constraints.maxWidth / (cardWidth + gridSpacing)).floor().clamp(1, 10);

                    final rowCount = (comicsList.length / crossAxisCount).ceil();

                    return ListView.builder(
                      padding: EdgeInsets.all(s(16.0)),
                      itemCount: rowCount,
                      itemBuilder: (context, rowIndex) {
                        final startIndex = rowIndex * crossAxisCount;
                        final rowItems = <Widget>[];
                        for (var i = 0; i < crossAxisCount; i++) {
                          final itemIndex = startIndex + i;
                          if (itemIndex < comicsList.length) {
                            final comic = comicsList[itemIndex];
                            rowItems.add(SizedBox(
                              width: cardWidth,
                              child: _buildComicCardWithSelection(
                                context,
                                comic,
                                cardWidth,
                                docsDirAsync.value,
                                s,
                                colors,
                                settings.showLabels,
                                settings.labelFocus,
                                settings.viewMode,
                                comicsList,
                              ),
                            ));
                          } else {
                            rowItems.add(SizedBox(width: cardWidth));
                          }
                          if (i < crossAxisCount - 1) {
                            rowItems.add(SizedBox(width: gridSpacing));
                          }
                        }
                        return Padding(
                          padding: EdgeInsets.only(bottom: gridSpacing),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: rowItems,
                          ),
                        );
                      },
                    );
                  },
                );
              } else {
                final groupedMap = _groupComics(comicsList, settings.groupBy, settings.libraryDir, settings.showMiscGroup);
                final sortedEntries = groupedMap.entries.toList()
                  ..sort((a, b) {
                    if (a.key == 'Miscellaneous') return 1;
                    if (b.key == 'Miscellaneous') return -1;
                    return (_sortAscending ? 1 : -1) * a.key.toLowerCase().compareTo(b.key.toLowerCase());
                  });

                final cardWidth = settings.cardSize == kCardSizeSmall
                    ? UIConstants.cardWidthSmall
                    : settings.cardSize == kCardSizeLarge
                        ? UIConstants.cardWidthLarge
                        : UIConstants.cardWidthMedium;

                return ListView.builder(
                  padding: EdgeInsets.all(s(16.0)),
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
                      title: groupName,
                      initialCollapsed: isCollapsed,
                      onToggleCollapsed: (val) {
                        _collapsedSections[groupName] = val;
                      },
                      itemCount: groupComics.length,
                      initialGridView: groupName == 'Miscellaneous',
                      contextMenuItems: [
                        MenuItemButton(
                          child: Text('Mark Group as Read', style: TextStyle(fontSize: s(14.0))),
                          onPressed: () async {
                            final db = ref.read(databaseProvider);
                            final now = DateTime.now().millisecondsSinceEpoch.toDouble();
                            for (final comic in groupComics) {
                              final targetPage = comic.pageCount ?? 1;
                              await db.updateComicProgress(comic.id, targetPage, now);
                            }
                          },
                        ),
                        MenuItemButton(
                          child: Text('Mark Group as Unread', style: TextStyle(fontSize: s(14.0))),
                          onPressed: () async {
                            final db = ref.read(databaseProvider);
                            final now = DateTime.now().millisecondsSinceEpoch.toDouble();
                            for (final comic in groupComics) {
                              await db.updateComicProgress(comic.id, 0, now);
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
                              final db = ref.read(databaseProvider);
                              for (final comic in groupComics) {
                                try {
                                  final file = File(comic.filePath);
                                  if (file.existsSync()) {
                                    file.deleteSync();
                                  }
                                  await db.deleteComic(comic.filePath);
                                } catch (e) {
                                  debugPrint('Failed to delete file: ${comic.filePath}');
                                }
                              }
                              ref.read(scanStateProvider.notifier).scan();
                            }
                          },
                        ),
                      ],
                      itemBuilder: (context, index) {
                        final comic = groupComics[index];
                        return _buildComicCardWithSelection(
                          context,
                          comic,
                          cardWidth,
                          docsDirAsync.value,
                          s,
                          colors,
                          settings.showLabels,
                          settings.labelFocus,
                          settings.viewMode,
                          groupComics,
                        );
                      },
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
      ),
      bottomNavigationBar: _isSelectionMode
          ? Container(
              color: colors['bg_header'],
              padding: EdgeInsets.symmetric(horizontal: s(16.0), vertical: s(12.0)),
              child: Row(
                children: [
                  Text(
                    '${_selectedFilePaths.length} selected',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colors['content_primary'],
                      fontSize: s(14.0),
                    ),
                  ),
                  const Spacer(),
                  // On a phone the actions are icons (their names as
                  // tooltips): the labelled buttons don't fit.
                  if (WindowSizeClass.of(context).isCompact) ...[
                    IconButton(
                      tooltip: 'Mark Read',
                      onPressed: () => _bulkMarkRead(true),
                      icon: AppIcon('action_read', size: s(20.0), color: colors['brand_primary']),
                    ),
                    IconButton(
                      tooltip: 'Mark Unread',
                      onPressed: () => _bulkMarkRead(false),
                      icon: AppIcon('action_unread', size: s(20.0), color: colors['content_secondary']),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: _bulkDelete,
                      icon: AppIcon('action_delete', size: s(20.0), color: colors['status_danger']),
                    ),
                  ] else ...[
                    TextButton.icon(
                      onPressed: () => _bulkMarkRead(true),
                      icon: AppIcon('action_read', size: s(18.0), color: colors['brand_primary']),
                      label: Text('Mark Read', style: TextStyle(color: colors['brand_primary'], fontSize: s(13.0))),
                    ),
                    SizedBox(width: s(8.0)),
                    TextButton.icon(
                      onPressed: () => _bulkMarkRead(false),
                      icon: AppIcon('action_unread', size: s(18.0), color: colors['content_secondary']),
                      label: Text('Mark Unread', style: TextStyle(color: colors['content_secondary'], fontSize: s(13.0))),
                    ),
                    SizedBox(width: s(8.0)),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors['status_danger'],
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _bulkDelete,
                      icon: AppIcon('action_delete', size: s(18.0)),
                      label: Text('Delete', style: TextStyle(fontSize: s(13.0))),
                    ),
                  ],
                ],
              ),
            )
          : null,
    ))));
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

  Widget _buildComicCard(
    BuildContext context,
    Comic comic,
    double cardWidth,
    String? docsDir,
    double Function(double) s,
    Map<String, Color> colors,
    bool showLabels,
    String labelFocus,
    String viewMode,
    // The list the card is shown in (Python context_paths).
    List<Comic> shelf,
  ) {
    File? coverFile;
    if (docsDir != null) {
      final coverPath = localCoverPath(docsDir, comic.filePath);
      final file = File(coverPath);
      if (file.existsSync()) {
        coverFile = file;
      }
    }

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
      labelTitle = p.basename(comic.filePath);
    } else {
      labelTitle = labels['primary'] != null && labels['primary']!.isNotEmpty
          ? labels['primary']!
          : p.basenameWithoutExtension(comic.filePath);
    }
    
    final subtitle = labels['secondary'] ?? '';

    final progressVal = comic.pageCount != null && comic.pageCount! > 0
        ? comic.currentPage / comic.pageCount!
        : 0.0;

    final isSelected = _selectedFilePaths.contains(comic.filePath);

    void showMenu(BuildContext cardContext) {
      if (_isSelectionMode) return;
      final renderBox = cardContext.findRenderObject() as RenderBox?;
      if (renderBox == null) return;
      final targetOffset = renderBox.localToGlobal(Offset.zero);
      final targetSize = renderBox.size;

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
      
      int bytes = 0;
      try {
        final file = File(comic.filePath);
        if (file.existsSync()) {
          bytes = file.lengthSync();
        }
      } catch (_) {}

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
            onPressed: () {
              setState(() {
                _isSelectionMode = true;
                _selectedFilePaths.add(comic.filePath);
              });
            },
          ),
          PopoverAction(
            iconName: 'action_read',
            tooltip: 'Mark Read',
            onPressed: () async {
              final db = ref.read(databaseProvider);
              await db.updateComicProgress(comic.id, comic.pageCount ?? 0, DateTime.now().millisecondsSinceEpoch / 1000.0);
            },
          ),
          PopoverAction(
            iconName: 'action_unread',
            tooltip: 'Mark Unread',
            onPressed: () async {
              final db = ref.read(databaseProvider);
              await db.updateComicProgress(comic.id, 0, 0.0);
            },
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
                        try {
                          File(comic.filePath).deleteSync();
                        } catch (_) {}
                        await ref.read(databaseProvider).deleteComic(comic.filePath);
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

    return Builder(
      builder: (cardContext) => ComicCard(
        title: labelTitle,
        subtitle: null, // Python drops the secondary label to let the primary label wrap
        localCoverFile: coverFile,
        progress: progressVal,
        isDimmed: _isSelectionMode && !isSelected,
        onTap: () {
          if (_isSelectionMode) {
            setState(() {
              if (isSelected) {
                _selectedFilePaths.remove(comic.filePath);
                if (_selectedFilePaths.isEmpty) {
                  _isSelectionMode = false;
                }
              } else {
                _selectedFilePaths.add(comic.filePath);
              }
            });
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ComicDetailView(localComic: comic, localShelf: shelf),
              ),
            );
          }
        },
        onLongPress: () {
          if (_isSelectionMode) {
            setState(() {
              if (isSelected) {
                _selectedFilePaths.remove(comic.filePath);
                if (_selectedFilePaths.isEmpty) {
                  _isSelectionMode = false;
                }
              } else {
                _selectedFilePaths.add(comic.filePath);
              }
            });
          } else {
            showMenu(cardContext);
          }
        },
        onSecondaryTapDown: (details) => showMenu(cardContext),
      ),
    );
  }

  Widget _buildComicCardWithSelection(
    BuildContext context,
    Comic comic,
    double cardWidth,
    String? docsDir,
    double Function(double) s,
    Map<String, Color> colors,
    bool showLabels,
    String labelFocus,
    String viewMode,
    // The list the card is shown in (Python context_paths).
    List<Comic> shelf,
  ) {
    Widget card =
        _buildComicCard(context, comic, cardWidth, docsDir, s, colors, showLabels, labelFocus, viewMode, shelf);
    if (_isSelectionMode) {
      final isSelected = _selectedFilePaths.contains(comic.filePath);
      card = Stack(
        children: [
          card,
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected ? colors['brand_primary']!.withOpacity(0.15) : Colors.transparent,
                  border: isSelected ? Border.all(color: colors['brand_primary']!, width: s(3.0)) : null,
                  borderRadius: BorderRadius.circular(s(6.0)),
                ),
              ),
            ),
          ),
          if (isSelected)
            Positioned(
              top: s(8.0),
              right: s(8.0),
              child: Container(
                decoration: BoxDecoration(
                  color: colors['brand_primary'],
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: s(4.0),
                      offset: Offset(0, s(2.0)),
                    ),
                  ],
                ),
                padding: EdgeInsets.all(s(4.0)),
                child: Icon(
                  Icons.check,
                  color: Colors.white,
                  size: s(16.0),
                ),
              ),
            ),
        ],
      );
    }
    return card;
  }

  List<Comic> _sortComics(List<Comic> list) {
    final sorted = List<Comic>.from(list);
    sorted.sort((a, b) {
      int cmp = 0;
      if (_sortBy == 'added_date') {
        cmp = a.fileMtime.compareTo(b.fileMtime);
      } else if (_sortBy == 'pub_date') {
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
        final titleA = a.title ?? p.basenameWithoutExtension(a.filePath);
        final titleB = b.title ?? p.basenameWithoutExtension(b.filePath);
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
              child: _sortBy == 'title' ? Icon(Icons.check, size: s(16.0), color: colors['brand_primary']) : null,
            ),
            onPressed: () => setState(() => _sortBy = 'title'),
            child: Text('Title', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: SizedBox(
              width: s(24.0),
              child: _sortBy == 'added_date' ? Icon(Icons.check, size: s(16.0), color: colors['brand_primary']) : null,
            ),
            onPressed: () => setState(() => _sortBy = 'added_date'),
            child: Text('Date Added', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: SizedBox(
              width: s(24.0),
              child: _sortBy == 'pub_date' ? Icon(Icons.check, size: s(16.0), color: colors['brand_primary']) : null,
            ),
            onPressed: () => setState(() => _sortBy = 'pub_date'),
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
            onPressed: () => setState(() => _sortAscending = true),
            child: Text('Ascending', style: TextStyle(fontSize: s(14.0))),
          ),
          MenuItemButton(
            leadingIcon: SizedBox(
              width: s(24.0),
              child: !_sortAscending ? Icon(Icons.check, size: s(16.0), color: colors['brand_primary']) : null,
            ),
            onPressed: () => setState(() => _sortAscending = false),
            child: Text('Descending', style: TextStyle(fontSize: s(14.0))),
          ),
        ],
        child: Text('Sort Direction', style: TextStyle(fontSize: s(14.0))),
      ),
    ];
  }

  void _enterSelectionMode() {
    setState(() => _isSelectionMode = true);
    _focusNode.requestFocus();
  }

  void _scan() => ref.read(scanStateProvider.notifier).scan();

  Future<void> _bulkMarkRead(bool read) async {
    final db = ref.read(databaseProvider);
    final selectedComics = ref.read(comicsStreamProvider).value?.where((c) => _selectedFilePaths.contains(c.filePath)) ?? [];
    for (final comic in selectedComics) {
      final targetPage = read ? (comic.pageCount ?? 0) : 0;
      final companion = ComicsCompanion(
        filePath: Value(comic.filePath),
        currentPage: Value(targetPage),
        lastRead: Value(read ? DateTime.now().millisecondsSinceEpoch.toDouble() / 1000 : null),
      );
      await db.upsertComic(companion);
    }
    setState(() {
      _selectedFilePaths.clear();
      _isSelectionMode = false;
    });
  }

  Future<void> _bulkDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Comics'),
        content: Text('Are you sure you want to delete ${_selectedFilePaths.length} selected comic(s) from disk and library?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final db = ref.read(databaseProvider);
    for (final filePath in _selectedFilePaths) {
      final file = File(filePath);
      if (file.existsSync()) {
        try {
          file.deleteSync();
        } catch (_) {}
      }
      await db.deleteComic(filePath);
    }

    setState(() {
      _selectedFilePaths.clear();
      _isSelectionMode = false;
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
        groups['Miscellaneous'] = miscGroup;
      }
    }

    for (final entry in groups.entries) {
      if (groupBy == kGroupBySeries && entry.key != 'Miscellaneous') {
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
    final titleA = a.title ?? p.basenameWithoutExtension(a.filePath);
    final titleB = b.title ?? p.basenameWithoutExtension(b.filePath);
    return titleA.toLowerCase().compareTo(titleB.toLowerCase());
  }
}

