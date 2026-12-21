import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/models/opds.dart';
import '../../data/api/download_manager.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../../data/opds/opds_http.dart';
import '../../core/metadata/comic_labels.dart';
import '../../data/reader/reader_book.dart';
import '../../data/local/comicbox.dart';
import '../../data/api/progression_sync.dart';
import 'feed_browser_view.dart';
import '../components/card_ribbon.dart';
import '../components/comic_card.dart';
import '../components/see_all_button.dart';
import '../feed/browse_trail.dart';
import '../reader/reader_screen.dart';

class ComicDetailView extends ConsumerStatefulWidget {
  final Comic? localComic;
  final Publication? remotePublication;
  final String? coverUrl;
  final Feed? feed;
  final bool showAppBar;
  final VoidCallback? onPopOverride;
  final void Function(String url, String title)? onNavigateToUrl;
  final void Function(Publication pub, String? coverUrl)? onNavigateToPublication;

  /// The catalog trail of the page this was opened from: the detail page
  /// keeps that page's header and adds itself to the breadcrumbs.
  final BrowseTrail? from;

  const ComicDetailView({
    super.key,
    this.localComic,
    this.remotePublication,
    this.coverUrl,
    this.feed,
    this.showAppBar = true,
    this.onPopOverride,
    this.onNavigateToUrl,
    this.onNavigateToPublication,
    this.from,
  });

  @override
  ConsumerState<ComicDetailView> createState() => _ComicDetailViewState();
}

class _ComicDetailRibbon extends ConsumerStatefulWidget {
  final String title;
  final String url;
  final Feed feed;

  /// The series' or collection's size, when the server gives it (Python
  /// _add_ribbon number_of_items).
  final int? numberOfItems;
  final void Function(String url, String title)? onNavigateToUrl;
  final void Function(Publication pub, String? coverUrl)? onNavigateToPublication;

  const _ComicDetailRibbon({
    required this.title,
    required this.url,
    required this.feed,
    this.numberOfItems,
    this.onNavigateToUrl,
    this.onNavigateToPublication,
    super.key,
  });

  @override
  ConsumerState<_ComicDetailRibbon> createState() => _ComicDetailRibbonState();
}

class _ComicDetailRibbonState extends ConsumerState<_ComicDetailRibbon> {
  Future<OPDSFeed>? _feedFuture;

  String _urlJoin(String base, String relative) {
    try {
      var resolved = Uri.parse(base).resolve(relative).toString();
      resolved = resolved.replaceAll('%7B', '{').replaceAll('%7D', '}');
      return resolved;
    } catch (_) {
      return relative;
    }
  }

  String? _getCoverUrl(Publication pub, String baseUrl) {
    if (pub.images != null && pub.images!.isNotEmpty) {
      final href = pub.images!.first.href;
      if (href != null) return _urlJoin(baseUrl, href);
    }
    if (pub.links != null) {
      for (final link in pub.links!) {
        final rel = link.rel;
        if (rel is String &&
            (rel.contains('image') || rel.contains('thumbnail'))) {
          if (link.href != null) return _urlJoin(baseUrl, link.href!);
        } else if (rel is List &&
            rel.any(
              (r) =>
                  r.toString().contains('image') ||
                  r.toString().contains('thumbnail'),
            )) {
          if (link.href != null) return _urlJoin(baseUrl, link.href!);
        }
      }
    }
    return null;
  }

  Map<String, String>? _getHeaders() {
    final Map<String, String> headers = {};
    if (widget.feed.authType == 'bearer' && widget.feed.bearerToken != null) {
      headers['Authorization'] = 'Bearer ${widget.feed.bearerToken}';
    } else if (widget.feed.authType == 'basic' &&
        widget.feed.username != null &&
        widget.feed.password != null) {
      final String credentials =
          '${widget.feed.username}:${widget.feed.password}';
      final String encoded = base64.encode(utf8.encode(credentials));
      headers['Authorization'] = 'Basic $encoded';
    }
    return headers;
  }

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() {
    final client = ref.read(opdsClientProvider);
    _feedFuture = client.getFeed(widget.url, feed: widget.feed);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<OPDSFeed>(
      future: _feedFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return const SizedBox.shrink();
        }
        final allItems = snapshot.data!.publications ?? [];
        if (allItems.isEmpty) return const SizedBox.shrink();
        final items = allItems.length > 15 ? allItems.sublist(0, 15) : allItems;

        final theme = ref.watch(themeProvider);
        final colors = theme.colors;
        double s(double val) => UIConstants.s(val);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: s(20.0),
                vertical: s(8.0),
              ),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: s(18.0),
                        fontWeight: FontWeight.bold,
                        color: colors['content_primary'],
                      ),
                    ),
                  ),
                  SizedBox(width: s(kSeeAllGap)),
                  SeeAllButton(
                    label: seeAllLabel(widget.numberOfItems),
                    colors: colors,
                    onPressed: () {
                      if (widget.onNavigateToUrl != null) {
                        widget.onNavigateToUrl!(widget.url, widget.title);
                      } else {
                        openCatalogPage(context, widget.feed, widget.url, widget.title, BrowseScope.maybeOf(context));
                      }
                    },
                  ),
                ],
              ),
            ),
            CardRibbon(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final pub = items[index];
                final coverUrl = _getCoverUrl(pub, widget.url);

                return ComicCard(
                  title: pub.metadata?.title ?? 'Unknown',
                  imageUrl: coverUrl,
                  headers: _getHeaders(),
                  onTap: () {
                    if (widget.onNavigateToPublication != null) {
                      widget.onNavigateToPublication!(pub, coverUrl);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ComicDetailView(
                            remotePublication: pub,
                            feed: widget.feed,
                            coverUrl: coverUrl,
                            from: BrowseScope.maybeOf(context),
                            onNavigateToUrl: widget.onNavigateToUrl,
                            onNavigateToPublication: widget.onNavigateToPublication,
                          ),
                        ),
                      );
                    }
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// A book's crumb when it has no title.
const String kUnknownBookTitle = 'Unknown Book';

/// Opens [url] of the catalog [feed] in a browser page titled [title],
/// continuing the trail [from].
void openCatalogPage(BuildContext context, Feed feed, String url, String title, BrowseTrail? from,
    {bool refresh = false}) {
  Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => FeedBrowserView(feed: feed.copyWith(url: url), title: title, from: from, refresh: refresh)),
  );
}

class _ComicDetailViewState extends ConsumerState<ComicDetailView> {
  /// The trail up to and including this page (Python history entry
  /// "detail", titled with the book's title); none outside a catalog.
  BrowseTrail? get _trail {
    final from = widget.from;
    if (from == null) return null;
    final title = (_activeRemotePub ?? widget.remotePublication)?.metadata?.title;
    return from.then(Crumb(title: title ?? kUnknownBookTitle, route: ModalRoute.of(context)!));
  }

  bool _isSummaryExpanded = false;
  Publication? _activeRemotePub;
  double? _remoteProgressionPct;
  int? _remoteProgressionPage;
  int? _remoteTotalPages;
  bool _isFetchingProgression = false;
  bool _isEnrichingMetadata = true;

  @override
  void initState() {
    super.initState();
    _activeRemotePub = widget.remotePublication;
    _initRemoteData();
  }

  Future<void> _initRemoteData() async {
    if (widget.remotePublication == null || widget.feed == null) return;
    Publication pub = widget.remotePublication!;
    final feed = widget.feed!;

    setState(() {
      _isFetchingProgression = true;
    });

    try {
      Link? selfLink;
      if (pub.links != null) {
        for (final link in pub.links!) {
          final type = link.type?.toLowerCase() ?? '';
          if (type.contains('application/webpub+json') ||
              type.contains('application/divina+json') ||
              type.contains('application/opds-publication+json') ||
              type.contains('application/opds+json')) {
            selfLink = link;
            break;
          }
        }
      }

      if (selfLink != null && selfLink.href != null) {
        try {
          final fullUrl = _urlJoin(feed.url, selfLink.href!);
          final opdsClient = ref.read(opdsClientProvider);
          final fullPub = await opdsClient.getPublication(fullUrl, feed: feed);
          if (mounted) {
            setState(() {
              if (fullPub.metadata?.title != null && fullPub.metadata!.title!.isNotEmpty) {
                _activeRemotePub = fullPub;
                pub = fullPub;
              } else {
                debugPrint('WARNING: ComicDetailView rejected enriched publication due to missing title!');
              }
            });
          }
        } catch (e) {
          debugPrint('Error upgrading metadata: $e');
        }
      }

      if (pub.readingOrder != null && pub.readingOrder!.isNotEmpty) {
        _remoteTotalPages = pub.readingOrder!.length;
      } else if (pub.metadata?.numberOfPages != null) {
        _remoteTotalPages = pub.metadata!.numberOfPages;
      }

      if (mounted) {
        setState(() {
          _isEnrichingMetadata = false;
        });
      }


      final syncService = ref.read(progressionSyncProvider);
      String? progUrl;
      if (pub.links != null) {
        const progRels = {
          'http://opds-spec.org/rel/progression',
          'http://opds-spec.org/progression',
          'http://readium.org/rel/progression',
          'http://readium.org/progression',
          'http://librarysimplified.org/terms/rel/state',
          'http://www.cantook.com/api/progression',
        };
        for (final link in pub.links!) {
          final rel = link.rel;
          if (rel is String && progRels.contains(rel)) {
            progUrl = link.href; break;
          } else if (rel is List) {
            for (final r in rel) {
              if (progRels.contains(r.toString())) {
                progUrl = link.href; break;
              }
            }
            if (progUrl != null) break;
          }
        }
      }
      
      if (progUrl != null) {
        final Map<String, String> headers = {};
        if (feed.authType == 'bearer' && feed.bearerToken != null) {
          headers['Authorization'] = 'Bearer ${feed.bearerToken}';
        } else if (feed.authType == 'basic' && feed.username != null && feed.password != null) {
          final String credentials = '${feed.username}:${feed.password}';
          final String encoded = base64.encode(utf8.encode(credentials));
          headers['Authorization'] = 'Basic $encoded';
        }
        
        final progData = await syncService.getProgression(_urlJoin(feed.url, progUrl), headers);
        if (mounted) {
          setState(() {
            if (progData != null) {
              double pct = 0.0;
              if (progData.containsKey('progression')) {
                pct = (progData['progression'] as num).toDouble();
              } else if (progData.containsKey('locator') && progData['locator'] is Map && (progData['locator'] as Map).containsKey('locations')) {
                final locs = (progData['locator'] as Map)['locations'];
                if (locs is Map && locs.containsKey('progression')) {
                  pct = (locs['progression'] as num).toDouble();
                }
              }
              _remoteProgressionPct = pct;
              if (_remoteTotalPages != null && _remoteTotalPages! > 0) {
                _remoteProgressionPage = (pct * _remoteTotalPages!).toInt() + 1;
                if (_remoteProgressionPage! > _remoteTotalPages!) {
                  _remoteProgressionPage = _remoteTotalPages!;
                }
              }
            }
            _isFetchingProgression = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isFetchingProgression = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isFetchingProgression = false;
        });
      }
    }
  }

  String _getCoverPath(String docsDir, String filePath) {
    var hashStr = 0;
    for (var i = 0; i < filePath.length; i++) {
      hashStr = 31 * hashStr + filePath.codeUnitAt(i);
    }
    final hashName = hashStr.abs().toString();
    return p.join(docsDir, 'comiccatcher', 'covers', '$hashName.jpg');
  }

  String _urlJoin(String base, String relative) {
    if (relative.startsWith('http://') || relative.startsWith('https://')) {
      return relative;
    }
    final baseUri = Uri.parse(base);
    return baseUri.resolve(relative).toString();
  }

  Link? _getAcquisitionLink(Publication pub) {
    if (pub.links == null) return null;
    for (final link in pub.links!) {
      final rel = link.rel;
      bool isAcq = false;
      if (rel is String) {
        isAcq =
            rel.startsWith('http://opds-spec.org/acquisition') ||
            rel == 'http://vaemendis.net/opds-pse/stream';
      } else if (rel is List) {
        isAcq = rel.any(
          (r) =>
              r.toString().startsWith('http://opds-spec.org/acquisition') ||
              r.toString() == 'http://vaemendis.net/opds-pse/stream',
        );
      }
      if (isAcq) return link;
    }
    return null;
  }

  Map<String, String> _getHeaders() {
    final Map<String, String> headers = {};
    final f = widget.feed;
    if (f == null) return headers;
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

  Future<void> _startDownload(
    Publication pub,
    Link acqLink,
    String libraryDir,
  ) async {
    final manager = ref.read(downloadManagerProvider);
    final baseUrl = widget.feed?.url ?? '';
    final downloadUrl = _urlJoin(baseUrl, acqLink.href ?? '');
    manager.startDownload(
      pub.identifier ?? pub.metadata?.title ?? 'unknown',
      pub.metadata?.title ?? 'Unknown Book',
      downloadUrl,
      _getHeaders(),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Started download of "${pub.metadata?.title ?? 'Unknown Book'}"',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteLocalComic(Comic comic) async {
    final file = File(comic.filePath);
    if (file.existsSync()) {
      try {
        file.deleteSync();
      } catch (_) {}
    }
    await ref.read(databaseProvider).deleteComic(comic.filePath);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Deleted "${comic.title ?? p.basenameWithoutExtension(comic.filePath)}"',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
    Navigator.pop(context);
  }

  /// The same reader as local comics, streaming this publication's pages.
  StreamReaderBook _streamBook(Publication pub, String? manifestUrl) => StreamReaderBook(
        publication: pub,
        manifestUrl: manifestUrl,
        feedUrl: widget.feed!.url,
        auth: FeedAuth.fromFeed(widget.feed!),
        deviceId: ref.read(settingsProvider).deviceId,
      );

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    final settings = ref.watch(settingsProvider);
    final docsDirAsync = ref.watch(appDocumentsDirProvider);
    final comicsAsync = ref.watch(comicsStreamProvider);
    final downloadTasks = ref.watch(downloadTasksProvider);
    final trail = _trail;

    double s(double val) => UIConstants.s(val);

    // 1. Resolve if this comic exists locally (even if we entered via remotePublication)
    Comic? activeLocalComic = widget.localComic;

    if (activeLocalComic == null &&
        widget.remotePublication != null &&
        comicsAsync.value != null) {
      final remoteTitleNorm =
          (widget.remotePublication?.metadata?.title ?? 'Unknown Book')
              .toLowerCase()
              .trim();
      for (final local in comicsAsync.value!) {
        if (local.title?.toLowerCase().trim() == remoteTitleNorm) {
          activeLocalComic = local;
          break;
        }
      }
    }

    final String series =
        activeLocalComic?.series ??
        widget.remotePublication?.metadata?.belongsTo?.series?.first.name ??
        '';
    final String issue =
        activeLocalComic?.issue ??
        widget.remotePublication?.metadata?.belongsTo?.series?.first.position
            ?.toString() ??
        '';
    final String volume = activeLocalComic?.volume ?? '';
    final String year =
        activeLocalComic?.year ??
        (widget.remotePublication?.metadata?.published != null
            ? widget.remotePublication!.metadata!.published!.split('-').first
            : '');
    String activeTitle = 'Unknown Book';
    String subtitle = '';
    String? opdsSeriesLine;
    String? opdsSeriesName;
    String? opdsSeriesPos;
    
    if (_activeRemotePub != null) {
      activeTitle = _activeRemotePub!.metadata?.title ?? 'Unknown Book';
      subtitle = _activeRemotePub!.metadata?.subtitle ?? '';
      
      final belongsTo = _activeRemotePub!.metadata?.belongsTo;
      if (belongsTo != null) {
        dynamic coll;
        if (belongsTo.series != null && belongsTo.series!.isNotEmpty) {
          coll = belongsTo.series![0];
        } else if (belongsTo.collection != null && belongsTo.collection!.isNotEmpty) {
          coll = belongsTo.collection![0];
        }
        if (coll != null && coll.name != null && coll.name!.isNotEmpty) {
          String pos = '';
          if (coll.position != null) {
            String pStr = coll.position.toString();
            if (pStr.endsWith('.0')) pStr = pStr.substring(0, pStr.length - 2);
            pos = ' #$pStr';
            opdsSeriesPos = pos;
          }
          opdsSeriesName = coll.name!;
          opdsSeriesLine = '${coll.name}$pos';
          
          if (opdsSeriesLine.toLowerCase().trim() == activeTitle.toLowerCase().trim() ||
              coll.name!.toLowerCase().trim() == activeTitle.toLowerCase().trim()) {
            opdsSeriesLine = null;
            opdsSeriesName = null;
          }
        }
      }
      
    } else if (activeLocalComic != null) {
      final meta = {
        'title': activeLocalComic.title ?? '',
        'series': series,
        'issue': issue,
        'volume': volume,
        'year': year,
      };
      final labels = Comicbox.generateComicLabels(meta, settings.labelFocus);
      activeTitle = labels['primary'] != null && labels['primary']!.isNotEmpty
          ? labels['primary']!
          : p.basenameWithoutExtension(activeLocalComic.filePath);
      subtitle = labels['secondary'] ?? '';
    }

    // Pre-calculate streamable logic
    bool isStreamable = false;
    String? manifestUrl;
    if (_activeRemotePub != null && widget.feed != null) {
      final links = _activeRemotePub!.links ?? [];
      final hasDivinaLink = links.any(
        (l) => l.type == 'application/divina+json',
      );
      isStreamable = _activeRemotePub!.isDivina || hasDivinaLink;

      for (final link in links) {
        if (link.type == 'application/webpub+json' ||
            link.type == 'application/divina+json' ||
            link.type == 'application/opds-publication+json') {
          if (link.href != null) {
            manifestUrl = _urlJoin(widget.feed!.url, link.href!);
          }
          break;
        }
      }

      if (_activeRemotePub!.readingOrder != null &&
          _activeRemotePub!.readingOrder!.isEmpty) {
        isStreamable = false;
      }
    }

    // 2. Setup Cover Image
    Widget coverWidget;
    File? coverFile;
    if (activeLocalComic != null && docsDirAsync.value != null) {
      final coverPath = _getCoverPath(
        docsDirAsync.value!,
        activeLocalComic.filePath,
      );
      final file = File(coverPath);
      if (file.existsSync()) {
        coverFile = file;
      }
    }

    if (coverFile != null) {
      coverWidget = Image.file(coverFile, fit: BoxFit.cover);
    } else if (widget.coverUrl != null && widget.coverUrl!.isNotEmpty) {
      coverWidget = Image.network(
        widget.coverUrl!,
        headers: _getHeaders(),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Center(
          child: AppIcon(
            'book',
            color: colors['content_secondary'],
            size: s(48.0),
          ),
        ),
      );
    } else if (_activeRemotePub?.images != null &&
        _activeRemotePub!.images!.isNotEmpty) {
      final firstImage = _activeRemotePub!.images!.first.href;
      coverWidget = Image.network(
        firstImage ?? '',
        headers: _getHeaders(),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Center(
          child: AppIcon(
            'book',
            color: colors['content_secondary'],
            size: s(48.0),
          ),
        ),
      );
    } else {
      coverWidget = Center(
        child: AppIcon(
          'book',
          color: colors['content_secondary'],
          size: s(48.0),
        ),
      );
    }

    // Aspect ratio & clickable Read trigger mapping like Python
    final bool isReadable =
        activeLocalComic != null ||
        (isStreamable && widget.feed != null && manifestUrl != null);
    Widget coverBlock = Container(
      width: s(200.0),
      height: s(300.0),
      decoration: BoxDecoration(
        color: colors['bg_item_hover'],
        borderRadius: BorderRadius.circular(s(6.0)),
        border: Border.all(color: colors['card_border']!, width: s(1.0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: GestureDetector(
        onTap: isReadable
            ? () {
                if (activeLocalComic != null) {
                  Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          ReaderScreen(book: LocalReaderBook(activeLocalComic!, ref.read(databaseProvider),
                labelFocus: LabelFocus.parse(ref.read(settingsProvider).labelFocus))),
                    ),
                  );
                } else if (isStreamable &&
                    widget.feed != null &&
                    manifestUrl != null) {
                  Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute(
                      builder: (context) => ReaderScreen(
                        book: _streamBook(_activeRemotePub!, manifestUrl!),
                      ),
                    ),
                  );
                }
              }
            : null,
        child: MouseRegion(
          cursor: isReadable
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          child: coverWidget,
        ),
      ),
    );

    // 3. Page Progression or Download Progress Bar
    Widget coverProgress = const SizedBox.shrink();
    String? progressText;
    double? progressPct;

    if (activeLocalComic != null &&
        activeLocalComic.pageCount != null &&
        activeLocalComic.pageCount! > 0) {
      final total = activeLocalComic.pageCount!;
      final current = activeLocalComic.currentPage;
      progressPct = current / total;

      if (current >= total && total > 1) {
        progressText = 'Finished: $total pages read';
      } else if (current > 1) {
        progressText =
            'Page $current of $total (${(progressPct * 100).toStringAsFixed(0)}%)';
      } else {
        progressText = '$total Pages';
      }
    } else if (_remoteProgressionPct != null || _remoteTotalPages != null) {
      final total = _remoteTotalPages ?? 0;
      final current =
          _remoteProgressionPage ??
          (_remoteProgressionPct != null && total > 0
              ? (_remoteProgressionPct! * total).toInt() + 1
              : 0);
      progressPct =
          _remoteProgressionPct ?? (total > 0 ? current / total : null);

      if (total <= 0) {
        if (progressPct != null && progressPct > 0) {
          progressText = 'Progress: ${(progressPct * 100).toStringAsFixed(0)}%';
        } else {
          progressText = '';
        }
      } else if (current >= total && total > 1) {
        progressText = 'Finished: $total pages read';
      } else if (current > 1) {
        if (progressPct != null) {
          progressText =
              'Page $current of $total (${(progressPct * 100).toStringAsFixed(0)}%)';
        } else {
          progressText = 'Page $current of $total';
        }
      } else {
        progressText = '$total Pages';
      }
    }

    if (progressPct != null && progressPct > 0) {
      coverProgress = ClipRRect(
        borderRadius: BorderRadius.zero,
        child: LinearProgressIndicator(
          value: progressPct,
          backgroundColor: Colors.transparent,
          color: progressPct >= 0.99
              ? colors['status_success']
              : colors['brand_primary'],
          minHeight: s(4.0),
        ),
      );
    }

    String? fileSizeStr;
    if (activeLocalComic != null) {
      final file = File(activeLocalComic.filePath);
      if (file.existsSync()) {
        final bytes = file.lengthSync();
        if (bytes < 1024) {
          fileSizeStr = '$bytes B';
        } else if (bytes < 1024 * 1024) {
          fileSizeStr = '${(bytes / 1024).toStringAsFixed(1)} KB';
        } else if (bytes < 1024 * 1024 * 1024) {
          fileSizeStr = '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
        } else {
          fileSizeStr =
              '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
        }
      }
    } else if (_activeRemotePub != null) {
      Link? acqLink = _getAcquisitionLink(_activeRemotePub!);
      final size = acqLink?.size ?? _activeRemotePub!.metadata?.numberOfBytes;
      if (size != null) {
        if (size < 1024) {
          fileSizeStr = '$size B';
        } else if (size < 1024 * 1024) {
          fileSizeStr = '${(size / 1024).toStringAsFixed(1)} KB';
        } else if (size < 1024 * 1024 * 1024) {
          fileSizeStr = '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
        } else {
          fileSizeStr =
              '${(size / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
        }
      }
    }

    Widget infoProgressText = const SizedBox.shrink();
    if ((progressText != null && progressText.isNotEmpty) ||
        fileSizeStr != null) {
      infoProgressText = Padding(
        padding: EdgeInsets.only(top: s(8.0)),
        child: RichText(
          text: TextSpan(
            children: [
              if (progressText != null && progressText.isNotEmpty)
                TextSpan(
                  text: progressText,
                  style: TextStyle(
                    fontSize: s(13.0),
                    fontWeight: FontWeight.w500,
                    color: colors['content_primary'],
                  ),
                ),
              if (progressText != null &&
                  progressText.isNotEmpty &&
                  fileSizeStr != null)
                TextSpan(
                  text: ' • ',
                  style: TextStyle(
                    fontSize: s(13.0),
                    fontWeight: FontWeight.w500,
                    color: colors['content_primary'],
                  ),
                ),
              if (fileSizeStr != null)
                TextSpan(
                  text: fileSizeStr,
                  style: TextStyle(
                    fontSize: s(13.0),
                    fontWeight: FontWeight.w500,
                    color: colors['content_secondary'],
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // 4. Resolve Remote Action Elements
    Link? acqLink;
    DownloadTask? downloadTask;
    if (_activeRemotePub != null) {
      acqLink = _getAcquisitionLink(_activeRemotePub!);
      if (acqLink != null) {
        downloadTask = downloadTasks[_activeRemotePub!.identifier];
      }
    }

    // 5. Build Info Column
    final roles = <String, String>{};
    final rolesOrig = <String, List<Contributor>>{};

    if (activeLocalComic != null) {
      if (activeLocalComic.writer?.isNotEmpty == true)
        roles['Writer'] = activeLocalComic.writer!;
      if (activeLocalComic.penciller?.isNotEmpty == true)
        roles['Penciller'] = activeLocalComic.penciller!;
      if (activeLocalComic.inker?.isNotEmpty == true)
        roles['Inker'] = activeLocalComic.inker!;
      if (activeLocalComic.colorist?.isNotEmpty == true)
        roles['Colorist'] = activeLocalComic.colorist!;
      if (activeLocalComic.letterer?.isNotEmpty == true)
        roles['Letterer'] = activeLocalComic.letterer!;
      if (activeLocalComic.editor?.isNotEmpty == true)
        roles['Editor'] = activeLocalComic.editor!;
      if (activeLocalComic.coverArtist?.isNotEmpty == true)
        roles['Cover Artist'] = activeLocalComic.coverArtist!;
    } else if (_activeRemotePub != null) {
      final meta = _activeRemotePub!.metadata;
      if (meta != null) {
        void addRole(String label, List<Contributor>? list) {
          if (list != null && list.isNotEmpty) {
            rolesOrig[label] = list;
            roles[label] = list.map((c) => c.name).join(', ');
          }
        }

        bool isOpds12 = false;
        if (meta.conformsTo != null) {
          if (meta.conformsTo is String) {
            isOpds12 = (meta.conformsTo as String).contains('opds1_2');
          } else if (meta.conformsTo is List) {
            isOpds12 = (meta.conformsTo as List).any((e) => e.toString().contains('opds1_2'));
          }
        }
        
        addRole(isOpds12 ? 'Author' : 'Writer', meta.authors);
        addRole('Artist', meta.artists);
        addRole('Penciller', meta.pencilers);
        addRole('Inker', meta.inkers);
        addRole('Colorist', meta.colorists);
        addRole('Letterer', meta.letterers);
        addRole('Cover Artist', meta.coverArtists);
        addRole('Editor', meta.editors);
        addRole('Contributor', meta.contributors);
      }
    }

    final artistCredits = Comicbox.formatArtistCredits(roles);

    String month = activeLocalComic?.month ?? '';
    if (activeLocalComic == null &&
        _activeRemotePub?.metadata?.published != null) {
      final parts = _activeRemotePub!.metadata!.published!.split('-');
      if (parts.length >= 2) month = parts[1];
    }
    final String pubDate = Comicbox.formatPublicationDate(month, year);

    final String summary =
        activeLocalComic?.summary ??
        widget.remotePublication?.metadata?.description ??
        '';

    // Description Truncation like Python (TRUNC_LIMIT = 400)
    Widget summaryWidget = const SizedBox.shrink();
    if (summary.isNotEmpty) {
      const int truncLimit = 400;
      final bool isLong = summary.length > truncLimit;
      final String displayText = (_isSummaryExpanded || !isLong)
          ? summary
          : '${summary.substring(0, truncLimit)}...';

      summaryWidget = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Summary',
            style: TextStyle(
              fontSize: s(14.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(6.0)),
          Text(
            displayText,
            style: TextStyle(
              fontSize: s(13.0),
              color: colors['content_primary'],
              height: 1.4,
            ),
          ),
          if (isLong)
            TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () {
                setState(() {
                  _isSummaryExpanded = !_isSummaryExpanded;
                });
              },
              child: Text(
                _isSummaryExpanded ? 'Show Less' : 'Show More',
                style: TextStyle(
                  fontSize: s(12.0),
                  fontWeight: FontWeight.bold,
                  color: colors['brand_primary'],
                ),
              ),
            ),
        ],
      );
    }

    // 6. Action Button Generation
    final List<Widget> actionButtons = [];
    if (activeLocalComic != null) {
      String readText = 'Read Now';
      final pct =
          activeLocalComic.pageCount != null && activeLocalComic.pageCount! > 0
          ? activeLocalComic.currentPage / activeLocalComic.pageCount!
          : 0.0;
      if (pct >= 0.99) {
        readText = 'Read Again';
      } else if (pct > 0.01 || activeLocalComic.currentPage > 1) {
        readText = 'Resume';
      }

      actionButtons.add(
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: colors['brand_primary'],
            foregroundColor: colors['text_on_accent'],
            minimumSize: Size(s(150.0), s(40.0)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(s(6.0)),
            ),
          ),
          icon: AppIcon('book', size: s(18.0)),
          label: Text(readText),
          onPressed: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (context) => ReaderScreen(book: LocalReaderBook(activeLocalComic!, ref.read(databaseProvider),
                labelFocus: LabelFocus.parse(ref.read(settingsProvider).labelFocus))),
              ),
            );
          },
        ),
      );
      actionButtons.add(SizedBox(width: s(12.0)));
      actionButtons.add(
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: colors['status_danger'],
            side: BorderSide(color: colors['status_danger']!),
            minimumSize: Size(s(150.0), s(40.0)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(s(6.0)),
            ),
          ),
          icon: AppIcon('action_delete', size: s(18.0)),
          label: const Text('Delete'),
          onPressed: () => _deleteLocalComic(activeLocalComic!),
        ),
      );
    } else if (_activeRemotePub != null) {
      final pub = _activeRemotePub!;
      if (isStreamable && widget.feed != null) {
        String readText = 'Read Now';
        if (_remoteProgressionPct != null) {
          if (_remoteProgressionPct! >= 0.99) {
            readText = 'Read Again';
          } else if (_remoteProgressionPct! > 0.01) {
            readText = 'Resume';
          }
        } else if (_remoteProgressionPage != null &&
            _remoteProgressionPage! > 1) {
          readText = 'Resume';
        }

        actionButtons.add(
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors['brand_primary'],
              foregroundColor: colors['text_on_accent'],
              minimumSize: Size(s(150.0), s(40.0)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(s(6.0)),
              ),
            ),
            icon: AppIcon('book', size: s(18.0)),
            label: Text(readText),
            onPressed: () {
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (context) => ReaderScreen(
                    book: _streamBook(pub, manifestUrl ?? pub.id),
                  ),
                ),
              );
            },
          ),
        );
        actionButtons.add(SizedBox(width: s(12.0)));
      }

      if (acqLink != null) {
        actionButtons.add(
          _buildRemoteDownloadActions(
            downloadTask,
            pub,
            acqLink,
            settings.libraryDir,
            s,
            colors,
          ),
        );
      }
    }

    // Metadata Key-Value helper rows
    Widget metadataRow(String label, String value) {
      if (value.trim().isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.symmetric(vertical: s(4.0)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: s(100.0),
              child: Text(
                '$label:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: s(13.0),
                  color: colors['content_secondary'],
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: s(13.0),
                  color: colors['content_primary'],
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget clickableMetadataRow(String label, List<Contributor> contributors) {
      if (contributors.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.symmetric(vertical: s(4.0)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: s(100.0),
              child: Text(
                '$label:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: s(13.0),
                  color: colors['content_secondary'],
                ),
              ),
            ),
            Expanded(
              child: Wrap(
                spacing: s(6.0),
                runSpacing: s(6.0),
                children: contributors.map((c) {
                  String? href;
                  if (c.links != null) {
                    for (final l in c.links!) {
                      if ((l.type ?? '').contains('opds')) {
                        href = l.href;
                        break;
                      }
                    }
                  }
                  return _buildBadge(
                    c.name,
                    colors: colors,
                    s: s,
                    onTap: href != null && widget.feed != null
                        ? () {
                            if (widget.onNavigateToUrl != null) {
                              widget.onNavigateToUrl!(_urlJoin(widget.feed!.url, href!), c.name);
                            } else {
                              openCatalogPage(context, widget.feed!, _urlJoin(widget.feed!.url, href!), c.name, _trail);
                            }
                          }
                        : null,
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      );
    }

    // 7. Full Screen Scrollable Content
    final Widget mainInfoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          activeTitle,
          style: TextStyle(
            fontSize: s(24.0),
            fontWeight: FontWeight.bold,
            color: colors['content_primary'],
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          SizedBox(height: s(4.0)),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: s(16.0),
              fontWeight: FontWeight.w500,
              color: colors['brand_primary'],
            ),
          ),
        ],
        if (opdsSeriesLine != null) ...[
          SizedBox(height: s(4.0)),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: opdsSeriesName!,
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
                if (opdsSeriesPos != null) TextSpan(text: opdsSeriesPos),
              ],
              style: TextStyle(
                fontSize: s(16.0),
                color: colors['content_primary'],
              ),
            ),
          ),
        ],
        if (activeLocalComic?.publisher?.isNotEmpty == true || _activeRemotePub?.metadata?.publishers?.isNotEmpty == true || pubDate.isNotEmpty) ...[
          SizedBox(height: s(4.0)),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: s(6.0),
            runSpacing: s(6.0),
            children: [
              if (activeLocalComic?.publisher?.isNotEmpty == true)
                Text(
                  activeLocalComic!.publisher!,
                  style: TextStyle(
                    fontSize: s(14.0),
                    color: colors['content_secondary'],
                  ),
                )
              else if (_activeRemotePub?.metadata?.publishers != null)
                ..._activeRemotePub!.metadata!.publishers!.map((p) {
                  String? href;
                  if (p.links != null) {
                    for (final l in p.links!) {
                      if ((l.type ?? '').contains('opds')) {
                        href = l.href;
                        break;
                      }
                    }
                  }
                  return _buildBadge(
                    p.name,
                    colors: colors,
                    s: s,
                    onTap: href != null && widget.feed != null
                        ? () {
                            if (widget.onNavigateToUrl != null) {
                              widget.onNavigateToUrl!(_urlJoin(widget.feed!.url, href!), p.name);
                            } else {
                              openCatalogPage(context, widget.feed!, _urlJoin(widget.feed!.url, href!), p.name, _trail);
                            }
                          }
                        : null,
                  );
                }),
                
              if (pubDate.isNotEmpty)
                Text(
                  ((activeLocalComic?.publisher?.isNotEmpty == true || _activeRemotePub?.metadata?.publishers?.isNotEmpty == true) ? ' • ' : '') + pubDate,
                  style: TextStyle(
                    fontSize: s(14.0),
                    color: colors['content_secondary'],
                  ),
                ),
            ],
          ),
        ],
        SizedBox(height: s(16.0)),
        Row(children: actionButtons),
        if (infoProgressText is Padding) ...[
          SizedBox(height: s(16.0)),
          infoProgressText,
        ],
        SizedBox(height: s(16.0)),
        for (final cred in artistCredits)
          if (cred.contains(':')) ...[
            Builder(
              builder: (context) {
                final parts = cred.split(':');
                final label = parts.first.trim();
                final value = parts.sublist(1).join(':').trim();

                if (_activeRemotePub != null) {
                  String sourceRole = label;
                  if (label == 'Artist' && !rolesOrig.containsKey('Artist')) {
                    sourceRole = 'Penciller';
                  }
                  final contributors = rolesOrig[sourceRole];
                  if (contributors != null && contributors.isNotEmpty) {
                    return clickableMetadataRow(label, contributors);
                  }
                }

                return metadataRow(label, value);
              },
            ),
          ],
        _buildGenreRow(activeLocalComic, colors, s),
        _buildWebLinksRow(activeLocalComic, colors, s),

        if (activeLocalComic != null) ...[
          metadataRow('File Path', activeLocalComic.filePath),
        ],
        SizedBox(height: s(16.0)),
        summaryWidget,
      ],
    );

    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.escape): const EscapeIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          EscapeIntent: CallbackAction<EscapeIntent>(
            onInvoke: (intent) {
              if (widget.onPopOverride != null) {
                widget.onPopOverride!();
              } else {
                Navigator.of(context).pop();
              }
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: colors['bg_main'],
            appBar: widget.showAppBar
                ? AppBar(
                    // In a catalog, the header of the page it came from (Python).
                    title: trail != null && widget.feed != null
                        ? CatalogHeaderTitle(
                            feed: widget.feed!,
                            browserTitle: trail.browserTitle,
                            onTap: () => goCatalogHome(
                              context,
                              trail,
                              (start) => openCatalogPage(context, widget.feed!, start, kStartCrumbTitle, trail, refresh: true),
                            ),
                          )
                        : const Text('Book Details'),
                    elevation: 0,
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () {
                        if (widget.onPopOverride != null) {
                          widget.onPopOverride!();
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  )
                : null,
            body: _withTrail(trail, colors, Align(
              alignment: Alignment.topCenter,
              child: Container(
                constraints: BoxConstraints(maxWidth: s(800.0)),
                padding: EdgeInsets.all(s(20.0)),
                child: Builder(
                  builder: (context) {
                    final List<Widget> ribbons = [];
                    if (_activeRemotePub != null && widget.feed != null && !_isEnrichingMetadata) {
                      final belongsTo = _activeRemotePub!.metadata?.belongsTo;
                      if (belongsTo != null) {
                        final seriesList = belongsTo.series ?? [];
                        for (final s in seriesList) {
                          if (s.links != null) {
                            for (final l in s.links!) {
                              if (l.href != null) {
                                ribbons.add(
                                  _ComicDetailRibbon(
                                    title: s.name ?? 'Series',
                                    url: _urlJoin(widget.feed!.url, l.href!),
                                    feed: widget.feed!,
                                    numberOfItems: s.numberOfItems,
                                    onNavigateToUrl: widget.onNavigateToUrl,
                                    onNavigateToPublication: widget.onNavigateToPublication,
                                  ),
                                );
                              }
                            }
                          }
                        }
                        final collectionList = belongsTo.collection ?? [];
                        for (final c in collectionList) {
                          if (c.links != null) {
                            for (final l in c.links!) {
                              if (l.href != null) {
                                ribbons.add(
                                  _ComicDetailRibbon(
                                    title: c.name ?? 'Collection',
                                    url: _urlJoin(widget.feed!.url, l.href!),
                                    feed: widget.feed!,
                                    numberOfItems: c.numberOfItems,
                                    onNavigateToUrl: widget.onNavigateToUrl,
                                    onNavigateToPublication: widget.onNavigateToPublication,
                                  ),
                                );
                              }
                            }
                          }
                        }
                      }

                      final links = _activeRemotePub!.links ?? [];
                      for (final link in links) {
                        final rel = link.rel;
                        bool isRelated = false;
                        if (rel is String) {
                          isRelated = rel == 'related';
                        } else if (rel is List) {
                          isRelated = rel.any((r) => r.toString() == 'related');
                        }
                        if (isRelated && link.href != null) {
                          final lType = (link.type ?? '').toLowerCase();
                          if (lType.contains('opds') ||
                              lType.contains('atom') ||
                              lType.contains('xml') ||
                              lType.contains('json')) {
                            ribbons.add(
                              _ComicDetailRibbon(
                                title: link.title ?? 'Related',
                                url: _urlJoin(widget.feed!.url, link.href!),
                                feed: widget.feed!,
                                onNavigateToUrl: widget.onNavigateToUrl,
                                onNavigateToPublication: widget.onNavigateToPublication,
                              ),
                            );
                          }
                        }
                      }
                    }

                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              if (constraints.maxWidth >= 550.0) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Column(
                                      children: [
                                        coverBlock,
                                        SizedBox(
                                          width: s(200.0),
                                          child: coverProgress,
                                        ),
                                      ],
                                    ),
                                    SizedBox(width: s(24.0)),
                                    Expanded(child: mainInfoColumn),
                                  ],
                                );
                              } else {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Center(child: coverBlock),
                                    coverProgress,
                                    SizedBox(height: s(20.0)),
                                    mainInfoColumn,
                                  ],
                                );
                              }
                            },
                          ),
                          if (ribbons.isNotEmpty) ...[
                            SizedBox(height: s(24.0)),
                            ...ribbons,
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            )),
          ),
        ),
      ),
    );
  }

  /// In a catalog: the breadcrumbs above [body] (wide layout), and the
  /// trail for the pages opened from inside it.
  Widget _withTrail(BrowseTrail? trail, Map<String, Color> colors, Widget body) {
    if (trail == null) return body;
    return BrowseScope(
      trail: trail,
      child: Column(children: [
        if (showBreadcrumbs(context)) BreadcrumbBar(crumbs: trail.crumbs, colors: colors),
        Expanded(child: body),
      ]),
    );
  }

  Widget _buildRemoteDownloadActions(
    DownloadTask? task,
    Publication pub,
    Link acqLink,
    String libraryDir,
    double Function(double) s,
    Map<String, Color> colors,
  ) {
    if (task == null) {
      return ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors['brand_primary'],
          foregroundColor: colors['text_on_accent'],
          minimumSize: Size(s(150.0), s(40.0)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(s(6.0)),
          ),
        ),
        icon: AppIcon('download', size: s(18.0)),
        label: const Text('Download'),
        onPressed: () => _startDownload(pub, acqLink, libraryDir),
      );
    }

    switch (task.status) {
      case kStatusPending:
        return Row(
          children: [
            OutlinedButton(
              onPressed: null,
              style: OutlinedButton.styleFrom(
                minimumSize: Size(s(120.0), s(40.0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(s(6.0)),
                ),
              ),
              child: Text('Pending...', style: TextStyle(fontSize: s(13.0))),
            ),
            SizedBox(width: s(8.0)),
            IconButton(
              icon: Icon(
                Icons.cancel,
                color: colors['status_danger'],
                size: s(22.0),
              ),
              onPressed: () => ref
                  .read(downloadManagerProvider)
                  .cancelDownload(pub.identifier),
            ),
          ],
        );
      case kStatusDownloading:
        return SizedBox(
          width: s(300.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(s(2.0)),
                      child: LinearProgressIndicator(
                        value: task.progress,
                        backgroundColor: colors['bg_item_hover'],
                        color: colors['brand_primary'],
                        minHeight: s(6.0),
                      ),
                    ),
                  ),
                  SizedBox(width: s(12.0)),
                  Text(
                    '${(task.progress * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: s(12.0),
                      fontWeight: FontWeight.bold,
                      color: colors['content_primary'],
                    ),
                  ),
                ],
              ),
              SizedBox(height: s(8.0)),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Downloading...',
                      style: TextStyle(
                        fontSize: s(12.0),
                        color: colors['content_secondary'],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(downloadManagerProvider)
                        .cancelDownload(pub.identifier),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: colors['status_danger'],
                        fontSize: s(13.0),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      case kStatusCompleted:
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: colors['status_success'],
            foregroundColor: colors['text_on_accent'],
            minimumSize: Size(s(150.0), s(40.0)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(s(6.0)),
            ),
          ),
          icon: AppIcon('check', size: s(18.0)),
          label: const Text('Downloaded'),
          onPressed: null,
        );
      case kStatusFailed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Failed: ${task.error ?? 'Unknown error'}',
              style: TextStyle(
                color: colors['status_danger'],
                fontSize: s(12.0),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: s(6.0)),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors['brand_primary'],
                foregroundColor: colors['text_on_accent'],
                minimumSize: Size(s(150.0), s(40.0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(s(6.0)),
                ),
              ),
              icon: AppIcon('download', size: s(18.0)),
              label: const Text('Retry Download'),
              onPressed: () => _startDownload(pub, acqLink, libraryDir),
            ),
          ],
        );
      case kStatusCancelled:
      default:
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: colors['brand_primary'],
            foregroundColor: colors['text_on_accent'],
            minimumSize: Size(s(150.0), s(40.0)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(s(6.0)),
            ),
          ),
          icon: AppIcon('download', size: s(18.0)),
          label: const Text('Download'),
          onPressed: () => _startDownload(pub, acqLink, libraryDir),
        );
    }
  }

  List<String> _getGenres(Comic? activeLocalComic) {
    final List<String> genres = [];
    if (activeLocalComic?.genre != null &&
        activeLocalComic!.genre!.isNotEmpty) {
      genres.addAll(
        activeLocalComic.genre!
            .split(RegExp(r'[,;]'))
            .map((g) => g.trim())
            .where((g) => g.isNotEmpty),
      );
    }
    final seen = <String>{};
    return genres.where((g) => seen.add(g.toLowerCase())).toList();
  }

  List<Map<String, String>> _getWebLinks(Comic? activeLocalComic) {
    final List<Map<String, String>> results = [];
    final webField = activeLocalComic?.web;
    if (webField != null && webField.isNotEmpty) {
      final urls = webField
          .split(',')
          .map((u) => u.trim())
          .where((u) => u.isNotEmpty);
      for (final url in urls) {
        String label = url;
        try {
          final uri = Uri.parse(url);
          var host = uri.host;
          if (host.startsWith('www.')) host = host.substring(4);
          if (host.isNotEmpty) label = host;
        } catch (_) {}
        results.add({'title': label, 'url': url});
      }
    }
    final remoteLinks = widget.remotePublication?.links;
    if (remoteLinks != null) {
      for (final link in remoteLinks) {
        if (link.href != null && link.type == 'text/html') {
          final rel = link.rel;
          bool isWebLink = false;
          if (rel is String) {
            isWebLink = (rel == 'alternate' || rel == 'related');
          } else if (rel is List) {
            isWebLink = rel.contains('alternate') || rel.contains('related');
          }
          if (isWebLink) {
            final resolvedUrl = _urlJoin(link.href!, '');
            String label = link.title ?? '';
            if (label.isEmpty) {
              try {
                final uri = Uri.parse(resolvedUrl);
                var host = uri.host;
                if (host.startsWith('www.')) host = host.substring(4);
                if (host.isNotEmpty) label = host;
              } catch (_) {
                label = resolvedUrl;
              }
            }
            results.add({'title': label, 'url': resolvedUrl});
          }
        }
      }
    }
    return results;
  }

  Future<void> _launchUrl(String url) async {
    if (Platform.isLinux) {
      await Process.run('xdg-open', [url]);
    } else if (Platform.isMacOS) {
      await Process.run('open', [url]);
    } else if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', url]);
    }
  }

  Widget _buildBadge(
    String label, {
    VoidCallback? onTap,
    required Map<String, Color> colors,
    required double Function(double) s,
  }) {
    final content = Container(
      padding: EdgeInsets.symmetric(horizontal: s(10.0), vertical: s(4.0)),
      decoration: BoxDecoration(
        color: onTap != null
            ? colors['brand_primary']!.withOpacity(0.15)
            : colors['bg_item_hover'],
        borderRadius: BorderRadius.circular(s(4.0)),
        border: Border.all(
          color: onTap != null
              ? colors['brand_primary']!
              : colors['layout_divider']!,
          width: s(1.0),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: s(12.0),
          color: onTap != null
              ? colors['brand_primary']
              : colors['content_primary'],
          fontWeight: FontWeight.w500,
        ),
      ),
    );

    if (onTap != null) {
      return InkWell(onTap: onTap, child: content);
    }
    return content;
  }

  Widget _buildGenreRow(
    Comic? activeLocalComic,
    Map<String, Color> colors,
    double Function(double) s,
  ) {
    if (activeLocalComic != null) {
      final genresList = _getGenres(activeLocalComic);
      if (genresList.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.symmetric(vertical: s(4.0)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: s(100.0),
              child: Text(
                'Genre:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: s(13.0),
                  color: colors['content_secondary'],
                ),
              ),
            ),
            Expanded(
              child: Wrap(
                spacing: s(6.0),
                runSpacing: s(6.0),
                children: genresList
                    .map((g) => _buildBadge(g, colors: colors, s: s))
                    .toList(),
              ),
            ),
          ],
        ),
      );
    }

    if (_activeRemotePub != null) {
      final remoteSubj = _activeRemotePub!.metadata?.subject;
      if (remoteSubj == null) return const SizedBox.shrink();

      final List<Widget> subjectBadges = [];
      if (remoteSubj is String) {
        if (remoteSubj.isNotEmpty) {
          subjectBadges.add(_buildSubjectBadge(remoteSubj, null, colors, s));
        }
      } else if (remoteSubj is List) {
        for (final item in remoteSubj) {
          if (item is String && item.isNotEmpty) {
            subjectBadges.add(_buildSubjectBadge(item, null, colors, s));
          } else if (item is Map && item.containsKey('name')) {
            final name = item['name'] as String?;
            String? href;
            if (item.containsKey('links') && item['links'] is List) {
              for (final l in item['links']) {
                if (l is Map && (l['type'] ?? '').contains('opds')) {
                  href = l['href'] as String?;
                  break;
                }
              }
            }
            if (name != null && name.isNotEmpty) {
              subjectBadges.add(_buildSubjectBadge(name, href, colors, s));
            }
          }
        }
      }

      if (subjectBadges.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.symmetric(vertical: s(4.0)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: s(100.0),
              child: Text(
                'Subjects:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: s(13.0),
                  color: colors['content_secondary'],
                ),
              ),
            ),
            Expanded(
              child: Wrap(
                spacing: s(6.0),
                runSpacing: s(6.0),
                children: subjectBadges,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildSubjectBadge(
    String name,
    String? href,
    Map<String, Color> colors,
    double Function(double) s,
  ) {
    return _buildBadge(
      name,
      colors: colors,
      s: s,
      onTap: href != null && widget.feed != null
          ? () {
              if (widget.onNavigateToUrl != null) {
                widget.onNavigateToUrl!(_urlJoin(widget.feed!.url, href), name);
              } else {
                openCatalogPage(context, widget.feed!, _urlJoin(widget.feed!.url, href), name, _trail);
              }
            }
          : null,
    );
  }

  Widget _buildWebLinksRow(
    Comic? activeLocalComic,
    Map<String, Color> colors,
    double Function(double) s,
  ) {
    final webLinks = _getWebLinks(activeLocalComic);
    if (webLinks.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(vertical: s(4.0)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: s(100.0),
            child: Text(
              'Links:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: s(13.0),
                color: colors['content_secondary'],
              ),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: s(6.0),
              runSpacing: s(6.0),
              children: webLinks
                  .map(
                    (wl) => _buildBadge(
                      wl['title']!,
                      onTap: () => _launchUrl(wl['url']!),
                      colors: colors,
                      s: s,
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
