import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/library/library_store.dart';
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/local/local_covers.dart';
import '../../data/models/opds.dart';
import '../../data/api/download_manager.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../../data/opds/opds_http.dart';
import '../../core/metadata/comic_labels.dart';
import '../../data/reader/reader_book.dart';
import '../../data/local/comicbox.dart';
import '../../core/feed/feed_navigation.dart';
import '../../core/feed/feed_page.dart';
import '../../core/util/url.dart';
import '../../core/metadata/publication_summary.dart';
import '../../core/feed/publication_detail.dart';
import '../../core/feed/feed_reconciler.dart';
import '../../core/opds/models.dart' as core;
import '../../data/feed/publication_loader.dart';
import '../../data/images/image_providers.dart';
import '../../data/opds/opds_providers.dart';
import '../feed/cover_image.dart';
import '../feed/feed_card.dart';
import '../feed/legacy_bridge.dart';
import 'feed_browser_view.dart';
import '../components/card_ribbon.dart';
import '../components/see_all_button.dart';
import '../feed/browse_trail.dart';
import '../feed/feed_space.dart';
import '../keys/page_keys.dart';
import '../reader/reader_screen.dart';
import '../style/window_size.dart';
import '../keys/view_help.dart';
import '../platform/open_link.dart';
import '../feed/book_download.dart';
import '../feed/quick_details.dart';
import '../components/downloads_button.dart';

class ComicDetailView extends ConsumerStatefulWidget {
  final Comic? localComic;

  /// A catalog's publication as its feed gave it, and the URL its links are
  /// relative to (the feed page it came from).
  final core.Publication? catalogPublication;
  final String? baseUrl;
  final String? coverUrl;
  final Feed? feed;
  final bool showAppBar;
  final VoidCallback? onPopOverride;
  final void Function(String url, String title)? onNavigateToUrl;
  final void Function(Publication pub, String? coverUrl)? onNavigateToPublication;

  /// The catalog trail of the page this was opened from: the detail page
  /// keeps that page's header and adds itself to the breadcrumbs.
  final BrowseTrail? from;

  /// The books this one was chosen among (Python context_pubs /
  /// context_paths): the catalog section's items, or the library's group,
  /// grid or folder. The reader offers the next and previous of them.
  final List<FeedItem>? catalogShelf;
  final List<Comic>? localShelf;

  const ComicDetailView({
    super.key,
    this.localComic,
    this.catalogPublication,
    this.baseUrl,
    this.coverUrl,
    this.feed,
    this.showAppBar = true,
    this.onPopOverride,
    this.onNavigateToUrl,
    this.onNavigateToPublication,
    this.from,
    this.catalogShelf,
    this.localShelf,
  });

  @override
  ConsumerState<ComicDetailView> createState() => _ComicDetailViewState();
}

/// Python _add_ribbon: at most this many cards in a detail carousel.
const int kDetailRibbonMaxItems = 15;

/// A series, collection or related feed under a book: its first books on
/// the browser's cards (Python FeedCardRibbon: small cards with labels).
class _ComicDetailRibbon extends ConsumerStatefulWidget {
  final String title;
  final String url;
  final Feed feed;

  /// The series' or collection's size, when the server gives it (Python
  /// _add_ribbon number_of_items).
  final int? numberOfItems;
  final void Function(String url, String title)? onNavigateToUrl;

  /// Reads one of its books (streamed): [base] is what its links are
  /// relative to.
  final void Function(FeedItem item, String base) onRead;

  const _ComicDetailRibbon({
    required this.title,
    required this.url,
    required this.feed,
    required this.onRead,
    this.numberOfItems,
    this.onNavigateToUrl,
  });

  @override
  ConsumerState<_ComicDetailRibbon> createState() => _ComicDetailRibbonState();
}

class _ComicDetailRibbonState extends ConsumerState<_ComicDetailRibbon> {
  late final FeedAuth _auth = FeedAuth.fromFeed(widget.feed);
  late final Future<List<FeedItem>> _items = _load();

  // port: feed_detail.py _load_carousel_data. The items' links are relative
  // to the carousel's own feed (Python resolves them against the detail
  // page's URL when opening one).
  Future<List<FeedItem>> _load() async {
    final feed = await ref.read(feedLoaderProvider(_auth)).getFeed(widget.url);
    final page = FeedReconciler.reconcile(feed, widget.url);
    return [
      for (final s in page.sections)
        if (s.sourceElement == kSourceRootPublications) ...s.items,
    ].take(kDetailRibbonMaxItems).toList();
  }

  void _openAll() {
    final onNavigate = widget.onNavigateToUrl;
    if (onNavigate != null) {
      onNavigate(widget.url, widget.title);
    } else {
      openCatalogPage(context, widget.feed, widget.url, widget.title, BrowseScope.maybeOf(context));
    }
  }

  /// Python _on_mini_detail_requested: a book's quick details beside its
  /// card ([card]'s context), with Details, Read (when it streams) and
  /// Download; no Select, the detail page selects nothing.
  void _quickDetails(BuildContext card, FeedItem item, List<FeedItem> items) {
    final box = card.findRenderObject() as RenderBox?;
    if (!hasQuickDetails(item) || box == null) return;
    final legacy = toLegacyPublication(item.rawPub!, widget.url);
    showQuickDetails(
      context: context,
      target: box.localToGlobal(Offset.zero) & box.size,
      item: item,
      baseUrl: widget.url,
      loader: ref.read(feedLoaderProvider(_auth)),
      colors: ref.read(themeProvider).colors,
      onDetails: () => _open(item, items),
      onRead: legacy != null && streamsPages(legacy) ? () => widget.onRead(item, widget.url) : null,
      onDownload: (url) => startBookDownload(
        context,
        ref,
        id: item.identifier,
        title: item.title,
        url: url,
        headers: authHeaders(_auth),
      ),
    );
  }

  void _open(FeedItem item, List<FeedItem> items) {
    final trail = BrowseScope.maybeOf(context);
    final folder = folderTarget(item, widget.url);
    if (folder != null) {
      openCatalogPage(context, widget.feed, folder, item.title, trail);
      return;
    }
    final pub = item.rawPub;
    if (pub == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ComicDetailView(
          catalogPublication: pub,
          baseUrl: widget.url,
          coverUrl: item.coverUrl,
          feed: widget.feed,
          from: trail,
          // New in v2: next / previous book within this carousel's books.
          catalogShelf: bookShelf(items, widget.url),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FeedItem>>(
      future: _items,
      builder: (context, snapshot) {
        final items = snapshot.data;
        // Python: the carousel stays hidden until it has items.
        if (items == null || items.isEmpty) return const SizedBox.shrink();

        final colors = ref.watch(themeProvider).colors;
        final metrics = CardMetrics.of(kCardSizeSmall, showLabels: true);
        final covers = ref.read(coverCacheProvider(_auth));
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
                    onPressed: _openAll,
                  ),
                ],
              ),
            ),
            CardRibbon(
              itemCount: items.length,
              cardHeight: metrics.height,
              itemExtent: metrics.width,
              itemBuilder: (context, index) => Builder(
                builder: (card) => FeedCard(
                  item: items[index],
                  metrics: metrics,
                  covers: covers,
                  colors: colors,
                  onTap: () => _open(items[index], items),
                  // Right-click, or a long press on touch.
                  onMenu: () => _quickDetails(card, items[index], items),
                  brandingUrl: widget.feed.iconUrl,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Whether the reader can stream [pub]'s pages: a Divina publication, or
/// one linking to its Divina manifest.
bool streamsPages(Publication pub) =>
    pub.isDivina || (pub.links ?? const <Link>[]).any((l) => l.type == kDivinaMime);

/// A Divina manifest's type.
const String kDivinaMime = 'application/divina+json';

/// The detail page's cover box.
const double kDetailCoverWidth = 200;
const double kDetailCoverHeight = 300;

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
    final title = (_activeRemotePub ?? _feedPub)?.metadata?.title;
    return from.then(Crumb(title: title ?? kUnknownBookTitle, route: ModalRoute.of(context)!));
  }

  bool _isSummaryExpanded = false;

  /// The book this page is about: the one it was opened on, then the one
  /// the reader moved on to (Python load_publication / load_path again).
  core.Publication? _catalogPub;
  String? _cardCover;
  Comic? _openedLocal;

  /// Its place on the shelf, if there is one.
  int? _shelfIndex;

  /// The book the reader has open (its last position is sent on return).
  ReaderBook? _readingBook;

  /// Counts book loads, so an older one finishing late is dropped.
  int _loading = 0;

  /// The feed's copy of a catalog book (v1 model, for display).
  Publication? _feedPub;

  /// The book shown: the feed's copy, then its full manifest (v1 model).
  Publication? _activeRemotePub;

  /// What [_activeRemotePub]'s links are relative to: the feed page, then
  /// the manifest's URL once it is loaded (Python _current_base_url).
  String _baseUrl = '';

  /// The loaded publication (v2 model) and its base, for re-reading progress.
  DetailPublication? _detail;
  double? _remoteProgressionPct;
  int? _remoteProgressionPage;
  int? _remoteTotalPages;
  bool _isFetchingProgression = false;
  bool _isEnrichingMetadata = true;

  /// What the feed page's links are relative to (the shelf's too).
  String get _pageUrl => widget.baseUrl ?? widget.feed?.url ?? '';

  /// The page's scroll, for the arrow and page keys.
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _catalogPub = widget.catalogPublication;
    _cardCover = widget.coverUrl;
    _openedLocal = widget.localComic;
    _shelfIndex = _findOnShelf();
    _showCatalogPub();
  }

  /// The opened book's place on its shelf (Python: by identifier, then
  /// title, for catalogs; by path for the library).
  int? _findOnShelf() {
    final local = _openedLocal;
    final comics = widget.localShelf;
    if (local != null && comics != null) {
      final i = comics.indexWhere((c) => c.filePath == local.filePath);
      return i < 0 ? null : i;
    }
    final pub = _catalogPub;
    final items = widget.catalogShelf;
    if (pub == null || items == null) return null;
    var i = items.indexWhere((it) => identical(it.rawPub, pub));
    if (i < 0 && pub.identifier.isNotEmpty) i = items.indexWhere((it) => it.rawPub?.identifier == pub.identifier);
    if (i < 0) i = items.indexWhere((it) => it.rawPub?.metadata?.title == pub.metadata?.title);
    return i < 0 ? null : i;
  }

  /// Shows [_catalogPub] as the feed gave it, then loads the rest.
  void _showCatalogPub() {
    final pub = _catalogPub;
    _baseUrl = _pageUrl;
    _feedPub = _activeRemotePub = pub == null ? null : toLegacyPublication(pub, _baseUrl);
    _detail = null;
    _remoteProgressionPct = null;
    _remoteProgressionPage = null;
    _remoteTotalPages = null;
    _isEnrichingMetadata = true;
    _initRemoteData();
  }

  // port: feed_detail.py load_publication: the full manifest, then the
  // server's reading progress.
  Future<void> _initRemoteData() async {
    final pub = _catalogPub;
    final feed = widget.feed;
    if (pub == null || feed == null) return;
    final loading = ++_loading;
    final auth = FeedAuth.fromFeed(feed);
    if (mounted) setState(() => _isFetchingProgression = true);

    final detail = await loadDetailPublication(ref.read(feedLoaderProvider(auth)), pub, _baseUrl);
    if (!mounted || loading != _loading) return;
    final full = toLegacyPublication(detail.pub, detail.baseUrl);
    setState(() {
      if (full != null && (full.metadata?.title?.isNotEmpty ?? false)) {
        _activeRemotePub = full;
        _baseUrl = detail.baseUrl;
      }
      final shown = _activeRemotePub;
      if (shown?.readingOrder?.isNotEmpty ?? false) {
        _remoteTotalPages = shown!.readingOrder!.length;
      } else if (shown?.metadata?.numberOfPages != null) {
        _remoteTotalPages = shown!.metadata!.numberOfPages;
      }
      _isEnrichingMetadata = false;
    });

    _detail = detail;
    await _loadProgression();
  }

  /// Python _fetch_progression: the server's reading progress, shown as the
  /// Read button's state and the page counter.
  Future<void> _loadProgression() async {
    final detail = _detail;
    final feed = widget.feed;
    if (detail == null || feed == null) return;
    final sync = ref.read(progressionSyncForProvider(FeedAuth.fromFeed(feed)));
    final progress = await loadDetailProgression(sync, detail.pub, detail.baseUrl);
    if (!mounted || !identical(detail, _detail)) return; // another book by now
    setState(() {
      _isFetchingProgression = false;
      if (progress == null) return;
      final pct = progress.fraction ?? 0.0;
      _remoteProgressionPct = pct;
      final total = _remoteTotalPages;
      if (progress.position != null && progress.position! > 0) {
        _remoteProgressionPage = progress.position;
      } else if (total != null && total > 0) {
        _remoteProgressionPage = ((pct * total).toInt() + 1).clamp(1, total);
      }
    });
  }

  /// A catalog book's cover: the card's, else the book's first image.
  String? get _remoteCoverUrl {
    final card = _cardCover;
    if (card != null && card.isNotEmpty) return card;
    final href = _activeRemotePub?.images?.firstOrNull?.href;
    return href == null || href.isEmpty ? null : _urlJoin(_baseUrl, href);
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
    startBookDownload(
      context,
      ref,
      id: pub.identifier ?? pub.metadata?.title ?? 'unknown',
      title: pub.metadata?.title ?? 'Unknown Book',
      url: _urlJoin(_baseUrl, acqLink.href ?? ''),
      headers: _getHeaders(),
    );
  }

  /// Opens the reader on [book], with this page's shelf. Afterwards
  /// re-reads the server's progress (Python on_exit_reader ->
  /// on_manual_refresh), once the reader's last position has reached it.
  Future<void> _read(ReaderBook book) async {
    _readingBook = book;
    final shelf = _readerShelf();
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          book: book,
          shelf: shelf,
          shelfIndex: shelf == null ? null : _shelfIndex,
          onShelfMove: _onShelfMove,
        ),
      ),
    );
    final last = _readingBook;
    if (last is StreamReaderBook) await last.flushProgress();
    if (mounted && _catalogPub != null) await _loadProgression();
  }

  void _readLocal(Comic comic) => _read(LocalReaderBook(comic, ref.read(databaseProvider), ref.read(libraryStoreProvider),
      labelFocus: LabelFocus.parse(ref.read(settingsProvider).labelFocus)));

  /// Python on_reader_transition_*: this page follows the reader to the
  /// shelf's book at [index].
  void _onShelfMove(int index, ReaderBook book) {
    _readingBook = book;
    if (!mounted) return;
    final comics = widget.localShelf;
    final items = widget.catalogShelf;
    setState(() {
      _shelfIndex = index;
      if (_openedLocal != null && comics != null) _openedLocal = comics[index];
    });
    if (_openedLocal == null && items != null) {
      _catalogPub = items[index].rawPub;
      _cardCover = items[index].coverUrl;
      _showCatalogPub(); // loads it, rebuilding as it goes
    }
  }

  /// The reader's shelf: this page's, as books the reader can open.
  ReaderShelf? _readerShelf() {
    final comics = widget.localShelf;
    if (_openedLocal != null && comics != null) {
      final db = ref.read(databaseProvider);
      final focus = LabelFocus.parse(ref.read(settingsProvider).labelFocus);
      final store = ref.read(libraryStoreProvider);
      return ReaderShelf(
        length: comics.length,
        bookAt: (i) {
          final book = LocalReaderBook(comics[i], db, store, labelFocus: focus);
          return ShelfBook(title: book.title, cover: LocalBookCover(comics[i].filePath), book: () => book);
        },
      );
    }
    final items = widget.catalogShelf;
    final feed = widget.feed;
    if (items == null || feed == null) return null;
    final auth = FeedAuth.fromFeed(feed);
    return ReaderShelf(
      length: items.length,
      bookAt: (i) {
        final item = items[i];
        final pub = item.rawPub!;
        final cover = item.coverUrl == null ? null : RemoteBookCover(item.coverUrl!, auth);
        return ShelfBook(
          title: item.title,
          cover: cover,
          book: () => _streamBookFor(pub, _pageUrl, BookInfo(formatOpdsPublication(pub), cover)),
        );
      },
    );
  }

  /// A shelf book to stream: its manifest, else its own URL (Python
  /// on_reader_transition_online: self_url).
  StreamReaderBook _streamBookFor(core.Publication pub, String base, BookInfo info) {
    String? self;
    for (final l in pub.links ?? const <core.Link>[]) {
      if (l.hasRel('self') && (l.href?.isNotEmpty ?? false)) {
        self = urljoin(base, l.href);
        break;
      }
    }
    return _streamBook(toLegacyPublication(pub, base)!, manifestUrl(pub, base) ?? self, base, info, pub);
  }

  /// The same reader as local comics, streaming this publication's pages.
  StreamReaderBook _streamBook(Publication pub, String? manifestUrl, [String? base, BookInfo? info, core.Publication? feedCopy]) =>
      StreamReaderBook(
        publication: pub,
        manifestUrl: manifestUrl,
        feedUrl: base ?? _baseUrl,
        auth: FeedAuth.fromFeed(widget.feed!),
        deviceId: ref.read(settingsProvider).deviceId,
        info: info ?? _currentInfo,
        feedCopy: feedCopy,
      );

  /// The book info for the book on this page: the loaded publication when
  /// there is one, else the feed's copy.
  BookInfo get _currentInfo {
    final pub = _detail?.pub ?? _catalogPub;
    final cover = _remoteCoverUrl;
    return BookInfo(
      pub == null ? const {} : formatOpdsPublication(pub),
      cover == null || widget.feed == null ? null : RemoteBookCover(cover, FeedAuth.fromFeed(widget.feed!)),
    );
  }

  Future<void> _readStream(Publication pub, String? manifestUrl) => _read(_streamBook(pub, manifestUrl));

  /// A carousel's book, streamed (its quick details' Read).
  void _readCarouselBook(FeedItem item, String base) {
    final feed = widget.feed;
    final cover = item.coverUrl;
    if (feed == null || item.rawPub == null) return;
    _read(_streamBookFor(item.rawPub!, base,
        BookInfo(formatOpdsPublication(item.rawPub!), cover == null ? null : RemoteBookCover(cover, FeedAuth.fromFeed(feed)))));
  }

  /// Python FeedDetailView / LocalDetailView get_help_popover_*: a
  /// catalog book can be downloaded (D), a library book not.
  @override
  Widget build(BuildContext context) => ViewHelp(
        title: _openedLocal != null ? 'Library Details Controls' : 'Comic Details Controls',
        sections: [
          (
            'DETAIL CONTROLS',
            [
              ('R / Enter', 'Read this comic'),
              if (_openedLocal == null) ('D', 'Download this comic'),
              ('Arrows', 'Scroll details'),
              ('Page Up / Page Down / Home / End', 'Scroll by a page, to the top or the end'),
              ('Esc', 'Go back'),
            ],
          ),
        ],
        onBack: _goBack,
        // Python: a catalog book's progress again (refresh_progress); a
        // library book's shows its database's, kept current.
        onRefresh: widget.feed == null ? null : _loadProgression,
        child: _buildView(context),
      );

  void _goBack() {
    if (widget.onPopOverride != null) {
      widget.onPopOverride!();
    } else {
      Navigator.of(context).pop();
    }
  }

  Widget _buildView(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    final settings = ref.watch(settingsProvider);
    final docsDirAsync = ref.watch(appDocumentsDirProvider);
    final comicsAsync = ref.watch(comicsStreamProvider);
    final downloadTasks = ref.watch(downloadTasksProvider);
    final trail = _trail;

    double s(double val) => UIConstants.s(val);

    // 1. Resolve if this comic exists locally (even if we entered via remotePublication).
    // A library comic follows its database row, so progress saved by the
    // reader shows on return (Python LocalDetailView.refresh_progress).
    Comic? activeLocalComic = _openedLocal;
    final opened = _openedLocal;
    if (opened != null) {
      activeLocalComic = comicsAsync.value?.where((c) => c.filePath == opened.filePath).firstOrNull ?? opened;
    }

    if (activeLocalComic == null &&
        _feedPub != null &&
        comicsAsync.value != null) {
      final remoteTitleNorm =
          (_feedPub?.metadata?.title ?? 'Unknown Book')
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
        _feedPub?.metadata?.belongsTo?.series?.first.name ??
        '';
    final String issue =
        activeLocalComic?.issue ??
        _feedPub?.metadata?.belongsTo?.series?.first.position
            ?.toString() ??
        '';
    final String volume = activeLocalComic?.volume ?? '';
    final String year =
        activeLocalComic?.year ??
        (_feedPub?.metadata?.published != null
            ? _feedPub!.metadata!.published!.split('-').first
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
          : ref.read(libraryStoreProvider).stemOf(activeLocalComic.filePath);
      subtitle = labels['secondary'] ?? '';
    }

    // Pre-calculate streamable logic
    bool isStreamable = false;
    String? manifestUrl;
    if (_activeRemotePub != null && widget.feed != null) {
      final links = _activeRemotePub!.links ?? [];
      isStreamable = streamsPages(_activeRemotePub!);

      for (final link in links) {
        if (link.type == 'application/webpub+json' ||
            link.type == 'application/divina+json' ||
            link.type == 'application/opds-publication+json') {
          if (link.href != null) {
            manifestUrl = _urlJoin(_baseUrl, link.href!);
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
      final coverPath = localCoverPath(docsDirAsync.value!, activeLocalComic.filePath);
      final file = File(coverPath);
      if (file.existsSync()) {
        coverFile = file;
      }
    }

    if (coverFile != null) {
      coverWidget = Image.file(coverFile, fit: BoxFit.cover);
    } else if (_remoteCoverUrl case final url? when widget.feed != null) {
      // Through the catalog's cover cache: its credentials and TLS policy.
      coverWidget = CoverImage(
        url: url,
        cache: ref.read(coverCacheProvider(FeedAuth.fromFeed(widget.feed!))),
        displayWidth: s(kDetailCoverWidth),
        placeholder: Center(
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
      width: s(kDetailCoverWidth),
      height: s(kDetailCoverHeight),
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
                  _readLocal(activeLocalComic);
                } else if (isStreamable &&
                    widget.feed != null &&
                    manifestUrl != null) {
                  _readStream(_activeRemotePub!, manifestUrl);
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
      final bytes = ref.watch(comicSizeProvider(activeLocalComic.filePath)).value;
      if (bytes != null) {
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

    // The keys' actions: Python keyPressEvent clicks Read and Download when
    // they are on. Read: a library copy, else a stream; Download: a catalog
    // book not in the library, not under way or done.
    final local = activeLocalComic;
    final remote = _activeRemotePub;
    final VoidCallback? readAction = local != null
        ? () => _readLocal(local)
        : (remote != null && isStreamable && widget.feed != null)
            ? () => _readStream(remote, manifestUrl ?? remote.id)
            : null;
    final downloadStatus = downloadTask?.status;
    final download = acqLink;
    final VoidCallback? downloadAction = local == null &&
            remote != null &&
            download != null &&
            (downloadStatus == null || downloadStatus == kStatusFailed || downloadStatus == kStatusCancelled)
        ? () => _startDownload(remote, download, settings.libraryDir)
        : null;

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
        _feedPub?.metadata?.description ??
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
        // No "Summary" heading: Python shows the text alone.
        children: [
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
          onPressed: () => _readLocal(activeLocalComic!),
        ),
      );
      // No Delete here: deleting is done from the library's own menus.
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
              _readStream(pub, manifestUrl ?? pub.id);
            },
          ),
        );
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
                              widget.onNavigateToUrl!(_urlJoin(_baseUrl, href!), c.name);
                            } else {
                              openCatalogPage(context, widget.feed!, _urlJoin(_baseUrl, href!), c.name, _trail);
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
                              widget.onNavigateToUrl!(_urlJoin(_baseUrl, href!), p.name);
                            } else {
                              openCatalogPage(context, widget.feed!, _urlJoin(_baseUrl, href!), p.name, _trail);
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
        // Wraps onto a second line on a narrow page rather than overflowing.
        Wrap(spacing: s(12.0), runSpacing: s(8.0), children: actionButtons),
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
          metadataRow('File Path', ref.read(libraryStoreProvider).displayPathOfComic(activeLocalComic.filePath)),
        ],
        SizedBox(height: s(16.0)),
        summaryWidget,
      ],
    );

    return PageKeys(
          scroll: _scroll,
          keys: {
            LogicalKeyboardKey.keyR: readAction,
            LogicalKeyboardKey.enter: readAction,
            LogicalKeyboardKey.numpadEnter: readAction,
            LogicalKeyboardKey.keyD: downloadAction,
          },
          child: Scaffold(
            backgroundColor: colors['bg_main'],
            appBar: widget.showAppBar
                ? AppBar(
                    // In a catalog, the header of the page it came from (Python).
                    title: trail != null && widget.feed != null
                        ? CatalogHeaderTitle(
                            feed: widget.feed!,
                            browserTitle: trail.browserTitle,
                            onTap: () => catalogHeaderTapped(
                              context,
                              trail,
                              (start) => openCatalogPage(context, widget.feed!, start, kStartCrumbTitle, trail, refresh: true),
                            ),
                          )
                        : const Text('Book Details'),
                    elevation: 0,
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: _goBack,
                    ),
                    actions: [?feedSpaceSearchAction(context), const DownloadsButton()],
                    bottom: feedSpaceAppBarBottom(context, colors, loading: false),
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
                                    onRead: _readCarouselBook,
                                    title: s.name ?? 'Series',
                                    url: _urlJoin(_baseUrl, l.href!),
                                    feed: widget.feed!,
                                    numberOfItems: s.numberOfItems,
                                    onNavigateToUrl: widget.onNavigateToUrl,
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
                                    onRead: _readCarouselBook,
                                    title: c.name ?? 'Collection',
                                    url: _urlJoin(_baseUrl, l.href!),
                                    feed: widget.feed!,
                                    numberOfItems: c.numberOfItems,
                                    onNavigateToUrl: widget.onNavigateToUrl,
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
                                onRead: _readCarouselBook,
                                title: link.title ?? 'Related',
                                url: _urlJoin(_baseUrl, link.href!),
                                feed: widget.feed!,
                                onNavigateToUrl: widget.onNavigateToUrl,
                              ),
                            );
                          }
                        }
                      }
                    }

                    // The progress bar runs under the cover, as wide as it,
                    // whether the cover is beside the details or above them.
                    final coverWithProgress = Column(
                      key: const ValueKey('detail-cover'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        coverBlock,
                        SizedBox(width: s(kDetailCoverWidth), child: coverProgress),
                      ],
                    );

                    return SingleChildScrollView(
                      controller: _scroll,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              // Cover beside the details unless the page is
                              // compact (classed by its own width).
                              if (!WindowSizeClass.forWidth(constraints.maxWidth).isCompact) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    coverWithProgress,
                                    SizedBox(width: s(24.0)),
                                    Expanded(child: mainInfoColumn),
                                  ],
                                );
                              } else {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Center(child: coverWithProgress),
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
        );
  }

  /// In a catalog: the breadcrumbs above [body] (wide layout), and the
  /// trail for the pages opened from inside it.
  Widget _withTrail(BrowseTrail? trail, Map<String, Color> colors, Widget body) {
    if (trail == null) return body;
    return BrowseScope(
      trail: trail,
      child: Column(children: [
        if (showBreadcrumbs(context, ref)) BreadcrumbBar(crumbs: trail.crumbs, colors: colors),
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
    final remoteLinks = _feedPub?.links;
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
                widget.onNavigateToUrl!(_urlJoin(_baseUrl, href), name);
              } else {
                openCatalogPage(context, widget.feed!, _urlJoin(_baseUrl, href), name, _trail);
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
                      onTap: () => openLink(wl['url']!),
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
