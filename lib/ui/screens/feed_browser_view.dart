import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/models/opds.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../components/comic_card.dart';
import '../components/card_ribbon.dart';
import '../components/mini_detail_popover.dart';
import '../components/grouped_section.dart';
import 'comic_detail_view.dart';
import '../../data/api/download_manager.dart';


class FeedBrowserView extends ConsumerStatefulWidget {
  final Feed feed;

  const FeedBrowserView({super.key, required this.feed});

  @override
  ConsumerState<FeedBrowserView> createState() => _FeedBrowserViewState();
}

class _FeedBrowserViewState extends ConsumerState<FeedBrowserView> {
  final List<String> _navigationStack = [];
  final TextEditingController _searchController = TextEditingController();
  OPDSFeed? _loadedFeed;
  bool _isLoading = false;
  dynamic _loadingError;
  String? _searchQuery;
  bool _isSelectionMode = false;
  final Set<Publication> _selectedPublications = {};
  final Map<String, bool> _collapsedSections = {};

  @override
  void initState() {
    super.initState();
    _navigationStack.add(widget.feed.url);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFeed();
    });
  }

  Future<void> _loadFeed({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _loadingError = null;
    });
    final client = ref.read(opdsClientProvider);
    try {
      final feed = await client.getFeed(
        _navigationStack.last,
        feed: widget.feed,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _loadedFeed = feed;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingError = e;
        _isLoading = false;
      });
    }
  }

  void _pushNavigation(String url) {
    setState(() {
      _loadedFeed = null;
      _navigationStack.add(_urlJoin(_navigationStack.last, url));
      _searchQuery = null;
      _searchController.clear();
    });
    _loadFeed();
  }

  void _popNavigation() {
    if (_navigationStack.length > 1) {
      setState(() {
        _loadedFeed = null;
        _navigationStack.removeLast();
        _searchQuery = null;
        _searchController.clear();
      });
      _loadFeed();
    }
  }

  void _replaceNavigation(String url) {
    setState(() {
      _loadedFeed = null;
      final current = _navigationStack.last;
      final resolved = _urlJoin(current, url);
      if (_navigationStack.isNotEmpty) {
        _navigationStack[_navigationStack.length - 1] = resolved;
      } else {
        _navigationStack.add(resolved);
      }
      _searchQuery = null;
      _searchController.clear();
    });
    _loadFeed();
  }

  void _executeSearch(String query, Link searchLink) {
    if (query.trim().isEmpty) return;
    final template = searchLink.href!;
    final resolvedSearchUrl = template.replaceAll('{searchTerms}', Uri.encodeComponent(query.trim()));
    setState(() {
      _loadedFeed = null;
      _navigationStack.add(_urlJoin(_navigationStack.last, resolvedSearchUrl));
      _searchQuery = query;
    });
    _loadFeed();
  }

  Link? _getPagingLink(OPDSFeed feed, String relation) {
    for (final link in feed.links) {
      if (link.hasRel(relation) && link.href != null) {
        return link;
      }
    }
    return null;
  }

  List<PopupMenuEntry<Link>> _buildFacetMenuItems(OPDSFeed feed, double Function(double) s, Map<String, Color> colors) {
    final List<PopupMenuEntry<Link>> items = [];
    if (feed.facets == null) return items;

    for (final group in feed.facets!) {
      final title = group.metadata.title ?? 'Filters';
      final links = group.links ?? [];
      if (links.isEmpty) continue;

      if (items.isNotEmpty) {
        items.add(const PopupMenuDivider());
      }

      // Header item (non-clickable)
      items.add(
        PopupMenuItem<Link>(
          enabled: false,
          child: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: s(12.0),
              color: colors['content_secondary'],
            ),
          ),
        ),
      );

      for (final link in links) {
        final isActive = link.properties != null && link.properties!['active'] == true;
        items.add(
          PopupMenuItem<Link>(
            value: link,
            child: Row(
              children: [
                SizedBox(
                  width: s(24.0),
                  child: isActive ? AppIcon('check', size: s(16.0), color: colors['brand_primary']) : null,
                ),
                Expanded(
                  child: Text(
                    link.title ?? 'Untitled',
                    style: TextStyle(
                      fontSize: s(14.0),
                      color: isActive ? colors['brand_primary'] : colors['content_primary'],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
    return items;
  }


  String _urlJoin(String base, String relative) {
    try {
      var resolved = Uri.parse(base).resolve(relative).toString();
      resolved = resolved.replaceAll('%7B', '{').replaceAll('%7D', '}');
      return resolved;
    } catch (_) {
      return relative;
    }
  }

  Map<String, String> _getHeaders() {
    final headers = <String, String>{};
    final f = widget.feed;
    if (f.authType == 'basic' && f.username != null && f.password != null) {
      final creds = '${f.username}:${f.password}';
      final base64Creds = base64.encode(utf8.encode(creds));
      headers['Authorization'] = 'Basic $base64Creds';
    } else if (f.authType == 'bearer' && f.bearerToken != null) {
      headers['Authorization'] = 'Bearer ${f.bearerToken}';
    } else if (f.authType == 'apikey' && f.apiKey != null) {
      headers['X-API-Key'] = f.apiKey!;
    }
    return headers;
  }

  Link? _getSearchLink(OPDSFeed feed) {
    for (final link in feed.links) {
      if (link.hasRel(kRelSearch) && link.templated && link.href != null) {
        return link;
      }
    }
    return null;
  }

  String? _getCoverUrl(Publication pub, String baseUrl) {
    if (pub.images != null && pub.images!.isNotEmpty) {
      final href = pub.images!.first.href;
      if (href != null) return _urlJoin(baseUrl, href);
    }
    if (pub.links != null) {
      for (final link in pub.links!) {
        final rel = link.rel;
        if (rel is String && (rel.contains('image') || rel.contains('thumbnail'))) {
          if (link.href != null) return _urlJoin(baseUrl, link.href!);
        } else if (rel is List && rel.any((r) => r.toString().contains('image') || r.toString().contains('thumbnail'))) {
          if (link.href != null) return _urlJoin(baseUrl, link.href!);
        }
      }
    }
    return null;
  }



  void _showGroupContextMenu(Offset position, _FeedSection section) {
    final theme = ref.read(themeProvider);
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(position.dx, position.dy, position.dx, position.dy),
      color: theme.colors['bg_main'],
      items: [
        PopupMenuItem(
          value: 'expand',
          child: Text('Expand All', style: TextStyle(color: theme.colors['content_primary'])),
        ),
        PopupMenuItem(
          value: 'collapse',
          child: Text('Collapse All', style: TextStyle(color: theme.colors['content_primary'])),
        ),
      ],
    ).then((value) {
      if (value == 'expand' || value == 'collapse') {
        final isCollapsed = value == 'collapse';
        setState(() {
          if (_loadedFeed != null) {
            final sections = _reconcileSections(_loadedFeed!);
            for (final sec in sections) {
              _collapsedSections[sec.title] = isCollapsed;
            }
          }
        });
      }
    });
  }

  List<_FeedSection> _reconcileSections(OPDSFeed feed) {
    final List<_FeedSection> sections = [];

    // 1. Reconcile Top-Level Navigation/Folders
    if (feed.navigation != null && feed.navigation!.isNotEmpty) {
      sections.add(_FeedSection(title: 'Browse', items: feed.navigation!, layout: SectionLayout.grid));
    }

    // 2. Reconcile OPDS 2.0 Groups (Recently Added, Continue Reading, etc.)
    if (feed.groups != null && feed.groups!.isNotEmpty) {
      for (final group in feed.groups!) {
        final List<dynamic> items = [];
        if (group.navigation != null) {
          items.addAll(group.navigation!);
        }
        if (group.publications != null) {
          items.addAll(group.publications!);
        }
        if (items.isNotEmpty) {
          String? groupUrl;
          if (group.links != null && group.links!.isNotEmpty) {
            final selfLink = group.links!.firstWhere(
              (l) => l.rel == 'self' || (l.rel is List && (l.rel as List).contains('self')), 
              orElse: () => Link(href: null, rel: '')
            );
            groupUrl = selfLink.href;
          }
          final count = group.metadata.numberOfItems;
          sections.add(_FeedSection(
            title: group.metadata.title ?? 'Group',
            items: items,
            layout: SectionLayout.ribbon,
            url: groupUrl,
            displayCount: (count != null && count > 0) ? '$count items' : null,
          ));
        }
      }
    }

    // 3. Reconcile Top-Level Publications/Books
    if (feed.publications != null && feed.publications!.isNotEmpty) {
      final count = feed.metadata?.numberOfItems;
      sections.add(_FeedSection(
        title: feed.metadata?.title ?? 'Publications',
        items: feed.publications!,
        layout: SectionLayout.grid,
        displayCount: (count != null && count > 0) ? '$count items' : null,
      ));
    }

    return sections;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    final settings = ref.watch(settingsProvider);
    double s(double val) => UIConstants.s(val);

    final prevLink = _loadedFeed != null ? _getPagingLink(_loadedFeed!, 'previous') : null;
    final nextLink = _loadedFeed != null ? _getPagingLink(_loadedFeed!, 'next') : null;

    String pageText = '';
    final currentPage = _loadedFeed?.metadata?.currentPage;
    final totalPages = _loadedFeed?.metadata?.numberOfPages;
    if (currentPage != null) {
      if (totalPages != null && totalPages > 0) {
        pageText = '$currentPage / $totalPages';
      } else {
        pageText = 'Page $currentPage';
      }
    }

    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.escape): const EscapeIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          EscapeIntent: CallbackAction<EscapeIntent>(
            onInvoke: (intent) {
              if (_isSelectionMode) {
                setState(() {
                  _isSelectionMode = false;
                  _selectedPublications.clear();
                });
              } else if (_navigationStack.length > 1) {
                _popNavigation();
              }
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: colors['bg_main'],
            appBar: AppBar(
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _selectedPublications.clear();
                    _isSelectionMode = false;
                  });
                },
              )
            : (_navigationStack.length > 1
                ? IconButton(
                    icon: AppIcon('back', size: s(24.0)),
                    onPressed: _popNavigation,
                  )
                : null),
        title: Text(
          _isSelectionMode
              ? '${_selectedPublications.length} Selected'
              : (_searchQuery != null
                  ? 'Search: "$_searchQuery"'
                  : (_loadedFeed?.metadata?.title ?? widget.feed.name)),
          style: TextStyle(
            fontSize: s(20.0),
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
                final allPubs = _extractAllPublications(_loadedFeed);
                setState(() {
                  _selectedPublications.addAll(allPubs);
                });
              },
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, size: s(24.0)),
              tooltip: 'Bulk Actions',
              onSelected: (value) {
                if (value == 'download') {
                  _downloadSelected();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem<String>(
                  value: 'download',
                  child: Text('Download Selected', style: TextStyle(fontSize: s(14.0))),
                ),
              ],
            ),
          ] else if (_loadedFeed != null) ...[
            IconButton(
              icon: Icon(Icons.check_box_outline_blank, size: s(24.0)),
              tooltip: 'Select Mode',
              onPressed: () {
                setState(() {
                  _isSelectionMode = true;
                });
              },
            ),
            if (prevLink != null || nextLink != null) ...[
              IconButton(
                icon: AppIcon('chevron_left', size: s(24.0)),
                onPressed: prevLink != null ? () => _replaceNavigation(prevLink.href!) : null,
              ),
              if (pageText.isNotEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: s(4.0)),
                  child: Center(
                    child: Text(
                      pageText,
                      style: TextStyle(
                        fontSize: s(14.0),
                        color: colors['content_secondary'],
                      ),
                    ),
                  ),
                ),
              IconButton(
                icon: AppIcon('chevron_right', size: s(24.0)),
                onPressed: nextLink != null ? () => _replaceNavigation(nextLink.href!) : null,
              ),
              SizedBox(width: s(8.0)),
            ],
            if (_loadedFeed!.facets != null && _loadedFeed!.facets!.isNotEmpty) ...[
              PopupMenuButton<Link>(
                icon: AppIcon('filter', size: s(24.0)),
                tooltip: 'Filters',
                onSelected: (link) {
                  if (link.href != null) {
                    _pushNavigation(link.href!);
                  }
                },
                itemBuilder: (context) => _buildFacetMenuItems(_loadedFeed!, s, colors),
              ),
            ],
            PopupMenuButton<String>(
              icon: Icon(Icons.tune, size: s(24.0)),
              tooltip: 'View Preferences',
              onSelected: (value) {
                if (value == 'toggle_labels') {
                  ref.read(settingsProvider.notifier).setShowLabels(!settings.showLabels);
                } else if (value == 'paging_standard') {
                  ref.read(settingsProvider.notifier).setOpdsPagingMode(kOpdsPagingStandard);
                } else if (value == 'paging_continuous') {
                  ref.read(settingsProvider.notifier).setOpdsPagingMode(kOpdsPagingContinuous);
                } else if (value == 'size_small') {
                  ref.read(settingsProvider.notifier).setCardSize('small');
                } else if (value == 'size_medium') {
                  ref.read(settingsProvider.notifier).setCardSize('medium');
                } else if (value == 'size_large') {
                  ref.read(settingsProvider.notifier).setCardSize('large');
                }
              },
              itemBuilder: (context) => [
                CheckedPopupMenuItem<String>(
                  value: 'toggle_labels',
                  checked: settings.showLabels,
                  child: Text('Show Labels', style: TextStyle(fontSize: s(14.0))),
                ),
                const PopupMenuDivider(),
                PopupMenuItem<String>(
                  enabled: false,
                  child: Text(
                    'Paging Mode',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colors['content_secondary'],
                      fontSize: s(12.0),
                    ),
                  ),
                ),
                CheckedPopupMenuItem<String>(
                  value: 'paging_standard',
                  checked: settings.opdsPagingMode == kOpdsPagingStandard,
                  child: Text('Standard Paging', style: TextStyle(fontSize: s(14.0))),
                ),
                CheckedPopupMenuItem<String>(
                  value: 'paging_continuous',
                  checked: settings.opdsPagingMode == kOpdsPagingContinuous,
                  child: Text('Continuous Scrolling', style: TextStyle(fontSize: s(14.0))),
                ),
                const PopupMenuDivider(),
                PopupMenuItem<String>(
                  enabled: false,
                  child: Text(
                    'Card Size',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colors['content_secondary'],
                      fontSize: s(12.0),
                    ),
                  ),
                ),
                CheckedPopupMenuItem<String>(
                  value: 'size_small',
                  checked: settings.cardSize == 'small',
                  child: Text('Small', style: TextStyle(fontSize: s(14.0))),
                ),
                CheckedPopupMenuItem<String>(
                  value: 'size_medium',
                  checked: settings.cardSize == 'medium',
                  child: Text('Medium', style: TextStyle(fontSize: s(14.0))),
                ),
                CheckedPopupMenuItem<String>(
                  value: 'size_large',
                  checked: settings.cardSize == 'large',
                  child: Text('Large', style: TextStyle(fontSize: s(14.0))),
                ),
              ],
            ),
          ],
          IconButton(
            icon: AppIcon('refresh', size: s(24.0)),
            onPressed: () => _loadFeed(forceRefresh: true),
          ),
        ],
      ),
      body: _buildBody(s, colors, settings),
    ))));
  }

  Widget _buildBody(double Function(double) s, Map<String, Color> colors, SettingsState settings) {
    if (_isLoading && _loadedFeed == null) {
      final iconUrl = widget.feed.iconUrl;
      return Stack(
        children: [
          // Background Logo
          Center(
            child: Opacity(
              opacity: 0.15,
              child: SizedBox(
                width: s(256.0),
                height: s(256.0),
              child: _buildBackgroundImage(iconUrl, s, colors),
              ),
            ),
          ),
          // Loading Spinner
          Center(
            child: CircularProgressIndicator(color: colors['brand_primary']),
          ),
        ],
      );
    }

    if (_loadingError != null && _loadedFeed == null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(s(20.0)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: s(48.0), color: colors['status_danger']),
              SizedBox(height: s(16.0)),
              Text(
                'Failed to load catalog',
                style: TextStyle(fontSize: s(16.0), fontWeight: FontWeight.bold, color: colors['content_primary']),
              ),
              SizedBox(height: s(8.0)),
              Text(
                _loadingError.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: s(14.0), color: colors['content_secondary']),
              ),
              SizedBox(height: s(16.0)),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors['brand_primary'],
                  foregroundColor: colors['text_on_accent'],
                ),
                onPressed: () => _loadFeed(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_loadedFeed == null) {
      return const Center(child: Text('No catalog data available'));
    }

    final searchLink = _getSearchLink(_loadedFeed!);
    final sections = _reconcileSections(_loadedFeed!);

    String? backgroundLogoUrl = widget.feed.iconUrl;
    if (_loadedFeed != null) {
      for (final link in _loadedFeed!.links) {
        if (link.hasRel('logo') || link.hasRel('icon')) {
          backgroundLogoUrl = link.href;
          if (link.hasRel('logo')) break;
        }
      }
    }

    return Stack(
      children: [
        // Background Logo
        Center(
          child: Opacity(
            opacity: 0.15,
            child: SizedBox(
              width: s(256.0),
              height: s(256.0),
              child: _buildBackgroundImage(backgroundLogoUrl, s, colors),
            ),
          ),
        ),
        Column(
          children: [
        if (searchLink != null && _searchQuery == null)
          Padding(
            padding: EdgeInsets.all(s(12.0)),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
              decoration: InputDecoration(
                hintText: 'Search catalog...',
                hintStyle: TextStyle(color: colors['content_secondary']),
                prefixIcon: AppIcon('search', color: colors['content_secondary'], size: s(20.0)),
                filled: true,
                fillColor: colors['card_bg'],
                contentPadding: EdgeInsets.symmetric(horizontal: s(16.0), vertical: s(8.0)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(s(6.0)),
                  borderSide: BorderSide(color: colors['card_border']!, width: s(1.0)),
                ),
              ),
              onSubmitted: (value) => _executeSearch(value, searchLink),
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = settings.cardSize == 'small'
                  ? UIConstants.cardWidthSmall
                  : settings.cardSize == 'large'
                      ? UIConstants.cardWidthLarge
                      : UIConstants.cardWidthMedium;

              final gridSpacing = UIConstants.cardSpacing;
              final crossAxisCount = (constraints.maxWidth / (cardWidth + gridSpacing)).floor().clamp(1, 10);

              if (sections.isEmpty) {
                return Center(
                  child: Text(
                    'This folder is empty',
                    style: TextStyle(fontSize: s(16.0), color: colors['content_secondary']),
                  ),
                );
              }

              return Padding(
                padding: EdgeInsets.all(s(16.0)),
                child: ListView.builder(
                  itemCount: sections.length,
                  itemBuilder: (context, index) {
                    final section = sections[index];
                    final isCollapsed = _collapsedSections[section.title] ?? false;
                    return GroupedSection(
                      title: section.title,
                      initialCollapsed: isCollapsed,
                      onToggleCollapsed: (val) {
                        _collapsedSections[section.title] = val;
                      },
                      itemCount: section.items.length,
                      displayCount: section.displayCount,
                      initialGridView: section.layout == SectionLayout.grid,
                      onSeeAll: section.url != null ? () => _pushNavigation(section.url!) : null,
                      onContextMenu: (pos) => _showGroupContextMenu(pos, section),
                      itemBuilder: (context, itemIndex) {
                        final item = section.items[itemIndex];
                        if (item is Link) {
                          return _buildFolderCard(context, item, cardWidth, s, colors, settings.showLabels);
                        } else if (item is Publication) {
                          return _buildBookCard(context, item, cardWidth, s, colors, settings.showLabels);
                        }
                        return const SizedBox.shrink();
                      },
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
        ),
      ],
    );
  }


  Widget _buildBookCard(
    BuildContext context,
    Publication pub,
    double cardWidth,
    double Function(double) s,
    Map<String, Color> colors,
    bool showLabels,
  ) {
    final coverUrl = _getCoverUrl(pub, _navigationStack.last);
    final title = pub.metadata?.title ?? 'Unknown Book';
    final isSelected = _selectedPublications.contains(pub);

    Widget card = Builder(
      builder: (cardContext) => ComicCard(
        title: title,
        subtitle: null, // Python drops the subtitle for feed cards to allow 2-line title wrap
        imageUrl: coverUrl,
        headers: _getHeaders(),
        isDimmed: _isSelectionMode && !isSelected,
        onTap: () {
          if (_isSelectionMode) {
            setState(() {
              if (isSelected) {
                _selectedPublications.remove(pub);
                if (_selectedPublications.isEmpty) _isSelectionMode = false;
              } else {
                _selectedPublications.add(pub);
              }
            });
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ComicDetailView(
                  remotePublication: pub,
                  coverUrl: coverUrl,
                  feed: widget.feed,
                ),
              ),
            );
          }
        },
        onLongPress: () {
          if (!_isSelectionMode) {
            setState(() {
              _isSelectionMode = true;
              _selectedPublications.add(pub);
            });
          }
        },
        onSecondaryTapDown: (details) {
          if (_isSelectionMode) return;
          final renderBox = cardContext.findRenderObject() as RenderBox?;
          if (renderBox == null) return;
          final targetOffset = renderBox.localToGlobal(Offset.zero);
          final targetSize = renderBox.size;
          
          final List<String> credits = [];
          final meta = pub.metadata;
          if (meta != null) {
            final List<String> authors = [];
            final authList = meta.authors ?? meta.contributors;
            if (authList != null) {
              authors.addAll(authList.map((c) => c.name));
            }
            if (authors.isNotEmpty) credits.add('Writer: ${authors.join(', ')}');
            
            final List<String> artists = [];
            final artList = meta.artists ?? meta.pencilers;
            if (artList != null) {
              artists.addAll(artList.map((c) => c.name));
            }
            if (artists.isNotEmpty) credits.add('Artist: ${artists.join(', ')}');
          }

          int? pages = meta?.numberOfPages;

          String? publisher;
          if (meta != null && meta.publishers != null && meta.publishers!.isNotEmpty) {
             publisher = meta.publishers!.map((p) => p.name).join(', ');
          }

          String? publishedYear;
          if (meta != null && meta.published != null) {
             final d = meta.published!;
             if (d.length >= 4) {
               publishedYear = d.substring(0, 4);
             }
          }

          String seriesText = '';
          if (meta != null && meta.belongsTo != null) {
            final seriesList = meta.belongsTo!.series ?? meta.belongsTo!.collection;
            if (seriesList != null && seriesList.isNotEmpty) {
              final sObj = seriesList.first;
              seriesText = sObj.name;
              if (sObj.position != null) {
                 String pStr = sObj.position.toString();
                 if (pStr.endsWith('.0')) pStr = pStr.substring(0, pStr.length - 2);
                 seriesText += ' #$pStr';
              }
            }
          }

          int? bytes = meta?.numberOfBytes;

          String? webUrl;
          if (pub.links != null) {
            final altHtmlLinks = pub.links!.where((l) => l.rel == 'alternate' && l.type != null && l.type!.contains('html'));
            if (altHtmlLinks.isNotEmpty) {
              webUrl = altHtmlLinks.first.href;
            }
          }

          showMiniDetailPopover(
            context: context,
            colors: colors,
            targetOffset: targetOffset,
            targetSize: targetSize,
            showCover: false, // Hidden in python Feed Browser
            title: title,
            subtitle: null,
            series: seriesText,
            credits: credits,
            publisher: publisher,
            published: publishedYear,
            pages: pages,
            bytes: bytes,
            description: pub.metadata?.description ?? 'No description available.',
            webUrl: webUrl,
            actions: [
              PopoverAction(
                iconName: 'eye',
                tooltip: 'Details',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ComicDetailView(
                        remotePublication: pub,
                        coverUrl: coverUrl,
                        feed: widget.feed,
                      ),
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
                    _selectedPublications.add(pub);
                  });
                },
              ),
              if (pub.links != null && pub.links!.any((l) => l.rel == 'http://opds-spec.org/acquisition'))
                PopoverAction(
                  iconName: 'download',
                  tooltip: 'Download',
                  onPressed: () {
                    final manager = ref.read(downloadManagerProvider);
                    final acqLink = pub.links!.firstWhere((l) => l.rel == 'http://opds-spec.org/acquisition');
                    if (acqLink.href != null && acqLink.href!.isNotEmpty) {
                      final downloadUrl = _urlJoin(_navigationStack.last, acqLink.href!);
                      manager.startDownload(
                        pub.metadata?.identifier ?? pub.metadata?.title ?? 'unknown',
                        pub.metadata?.title ?? 'Unknown Book',
                        downloadUrl,
                        _getHeaders(),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Started download', style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
                      );
                    }
                  },
                ),
            ],
          );
        },
      ),
    );

    if (_isSelectionMode) {
      return Stack(
        children: [
          card,
          Positioned(
            top: s(8.0),
            left: s(8.0),
            child: Container(
              decoration: BoxDecoration(
                color: colors['bg_main'],
                shape: BoxShape.circle,
              ),
              child: Checkbox(
                value: isSelected,
                activeColor: colors['brand_primary'],
                onChanged: (val) {
                  setState(() {
                    if (val == true) {
                      _selectedPublications.add(pub);
                    } else {
                      _selectedPublications.remove(pub);
                      if (_selectedPublications.isEmpty) _isSelectionMode = false;
                    }
                  });
                },
              ),
            ),
          ),
          if (isSelected)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    color: colors['brand_primary']!.withOpacity(0.15),
                    border: Border.all(color: colors['brand_primary']!, width: s(3.0)),
                    borderRadius: BorderRadius.circular(s(8.0)),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return card;
  }

  Widget _buildFolderCard(
    BuildContext context,
    Link link,
    double cardWidth,
    double Function(double) s,
    Map<String, Color> colors,
    bool showLabels,
  ) {
    final coverUrl = link.properties != null ? link.properties!['thumbnail'] as String? : null;
    final String? resolvedCoverUrl = coverUrl != null ? _urlJoin(_navigationStack.last, coverUrl) : null;
    return ComicCard(
      title: link.title ?? 'Subfolder',
      isFolder: true,
      imageUrl: resolvedCoverUrl,
      headers: _getHeaders(),
      onTap: () {
        if (_isSelectionMode) return; // Do not navigate if in selection mode
        if (link.href != null) {
          _pushNavigation(link.href!);
        }
      },
    );
  }

  List<Publication> _extractAllPublications(OPDSFeed? feed) {
    if (feed == null) return [];
    final List<Publication> pubs = [];
    if (feed.publications != null) {
      pubs.addAll(feed.publications!);
    }
    if (feed.groups != null) {
      for (final group in feed.groups!) {
        if (group.publications != null) {
          pubs.addAll(group.publications!);
        }
      }
    }
    return pubs;
  }

  Future<void> _downloadSelected() async {
    final manager = ref.read(downloadManagerProvider);
    final settings = ref.read(settingsProvider);
    for (final pub in _selectedPublications) {
      final acqLink = pub.links?.firstWhere(
        (link) => link.rel != null && link.rel!.contains('http://opds-spec.org/acquisition'),
        orElse: () => Link(href: null, rel: ''),
      );
      if (acqLink != null && acqLink.href != null) {
        final downloadUrl = _urlJoin(_navigationStack.last, acqLink.href!);
        manager.startDownload(
          pub.identifier ?? pub.metadata?.title ?? 'unknown',
          pub.metadata?.title ?? 'Unknown Book',
          downloadUrl,
          _getHeaders(),
        );
      }
    }
    setState(() {
      _selectedPublications.clear();
      _isSelectionMode = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Started bulk download', style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
    );
  }

  Widget _buildBackgroundImage(String? url, double Function(double) s, Map<String, Color> colors) {
    if (url == null || url.isEmpty) {
      return AppIcon('feeds', size: s(256.0), color: colors['content_secondary']);
    }
    if (url.startsWith('data:image')) {
      try {
        final base64String = url.split(',').last.replaceAll(RegExp(r'\s+'), '');
        final padded = base64String.padRight((base64String.length + 3) ~/ 4 * 4, '=');
        return Image.memory(
          base64Decode(padded),
          fit: BoxFit.contain,
          errorBuilder: (ctx, err, stack) => AppIcon('feeds', size: s(256.0), color: colors['content_secondary']),
        );
      } catch (_) {
        return AppIcon('feeds', size: s(256.0), color: colors['content_secondary']);
      }
    }
    return Image.network(
      url,
      fit: BoxFit.contain,
      errorBuilder: (ctx, err, stack) => AppIcon('feeds', size: s(256.0), color: colors['content_secondary']),
    );
  }
}

enum SectionLayout { grid, ribbon }

class _FeedSection {
  final String title;
  final List<dynamic> items; // Mix of Link (folders) and Publication (books)
  final SectionLayout layout;
  final String? url;
  final String? displayCount;
  _FeedSection({required this.title, required this.items, required this.layout, this.url, this.displayCount});
}
