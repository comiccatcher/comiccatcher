import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../l10n/l10n.dart';
import '../../core/platform/app_mode.dart';
import '../../core/platform/card_scale.dart';
import '../../data/library/library_store.dart';
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../feed/view_options.dart';
import '../../data/local/local_covers.dart';
import '../../data/api/download_manager.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../components/app_storage_comics.dart' show appStorageName;
import '../components/debug_bar.dart';
import '../../data/opds/opds_http.dart';
import '../../core/metadata/comic_labels.dart';
import '../../data/reader/reader_book.dart';
import '../../data/reader/catalog_books.dart';
import '../../data/local/comicbox.dart';
import '../../core/feed/feed_navigation.dart';
import '../../core/feed/feed_page.dart';
import '../../core/util/url.dart';
import '../../core/metadata/publication_summary.dart';
import '../../core/metadata/formatting.dart' show formatFileSize, seriesInTitle, seriesNumberText, seriesText;
import '../../core/feed/publication_detail.dart';
import '../../core/feed/feed_reconciler.dart';
import '../../core/opds/coerce.dart' show asList;
import '../../core/opds/models.dart' as core;
import '../../data/feed/publication_loader.dart';
import '../../data/images/image_providers.dart';
import '../../data/opds/opds_providers.dart';
import '../feed/cover_image.dart';
import '../feed/feed_card.dart';
import 'feed_browser_view.dart';
import '../components/card_ribbon.dart';
import '../components/see_all_button.dart';
import '../feed/browse_trail.dart';
import '../feed/feed_space.dart';
import '../keys/page_keys.dart';
import '../components/meta_badge.dart';
import '../reader/reader_screen.dart';
import '../style/window_size.dart';
import '../keys/tv_focus.dart';
import '../keys/view_help.dart';
import '../platform/open_link.dart';
import '../feed/book_download.dart';
import '../feed/quick_details.dart';
import '../components/downloads_button.dart';
import '../components/description_view.dart';
import '../../core/metadata/description_text.dart';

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
    final titles = feedFallbackTitles(context.l10n);
    final feed = await ref.read(feedLoaderProvider(_auth)).getFeed(widget.url);
    final page = FeedReconciler.reconcile(feed, widget.url,
        allowNonComics: ref.read(settingsProvider).allowNonComics, titles: titles);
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
    showQuickDetails(
      context: context,
      target: box.localToGlobal(Offset.zero) & box.size,
      item: item,
      baseUrl: widget.url,
      loader: ref.read(feedLoaderProvider(_auth)),
      colors: ref.read(themeProvider).colors,
      onDetails: () => _open(item, items),
      onRead: streamsPages(item.rawPub!) ? () => widget.onRead(item, widget.url) : null,
      allowNonComics: ref.read(settingsProvider).allowNonComics,
      tv: ref.read(appModeProvider) == AppMode.tv,
      seriesFirst: seriesFirstIn(ref, widget.feed),
      onDownload: (url) => startBookDownload(
        context,
        ref,
        id: item.identifier,
        title: item.title,
        url: url,
        headers: feedHeaders(_auth),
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
        final tv = ref.watch(appModeProvider) == AppMode.tv;
        // Their size fixed (Python's small cards); labels as the catalog's.
        final metrics =
            CardMetrics.of(kDetailCardScale, showLabels: ref.watch(settingsProvider.select((st) => st.showLabels)));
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
                    label: seeAllLabel(context.l10n, widget.numberOfItems),
                    colors: colors,
                    onPressed: _openAll,
                  ),
                ],
              ),
            ),
            CardRibbon(
              itemCount: items.length,
              cardHeight: metrics.height,
              itemExtent: metrics.ribbonExtent,
              itemBuilder: (context, index) {
                Widget card({bool focused = false}) => Builder(
                      builder: (card) => FeedCard(
                        item: items[index],
                        metrics: metrics,
                        covers: covers,
                        colors: colors,
                        atCursor: focused,
                        onTap: () => _open(items[index], items),
                        // Right-click, or a long press on touch.
                        onMenu: () => _quickDetails(card, items[index], items),
                        brandingUrl: widget.feed.iconUrl,
                        seriesFirst: seriesFirstIn(ref, widget.feed),
                      ),
                    );
                // TV: the D-pad's card (its own InkWell's focus) is ringed
                // as at the cursor.
                if (!tv) return card();
                return TvFocusMark(builder: (focused) => card(focused: focused));
              },
            ),
          ],
        );
      },
    );
  }
}

/// Whether the reader can stream [pub]'s pages: a Divina publication, or
/// one linking to its Divina manifest.
bool streamsPages(core.Publication pub) =>
    pub.isDivina || (pub.links ?? const <core.Link>[]).any((l) => l.type == kDivinaMime);

/// A Divina manifest's type.
const String kDivinaMime = 'application/divina+json';

/// The detail page's cover box.
const double kDetailCoverWidth = 200;
const double kDetailCoverHeight = 300;

/// A catalog book's limits, under its buttons (Python feed_detail: the
/// buttons stay, greyed out, and this says why).
const String kAcquisitionNoteSeparator = ' • ';

/// Python meta_status_hint's margin-top.
const double kAcquisitionNoteGap = 5.0;

/// Opens [url] of the catalog [feed] in a browser page titled [title],
/// continuing the trail [from].
void openCatalogPage(BuildContext context, Feed feed, String url, String title, BrowseTrail? from,
    {bool refresh = false}) {
  Navigator.push(context, catalogPageRoute(feed, url, title, from, refresh: refresh));
}

/// The route of a catalog page at [url].
Route<void> catalogPageRoute(Feed feed, String url, String title, BrowseTrail? from, {bool refresh = false}) =>
    MaterialPageRoute(
        builder: (_) => FeedBrowserView(feed: feed.copyWith(url: url), title: title, from: from, refresh: refresh));

class _ComicDetailViewState extends ConsumerState<ComicDetailView> {
  /// The trail up to and including this page (Python history entry
  /// "detail", titled with the book's title); none outside a catalog.
  BrowseTrail? get _trail {
    final from = widget.from;
    if (from == null) return null;
    final title = (_activeRemotePub ?? _feedPub)?.metadata?.title;
    return from.then(Crumb(title: title ?? context.l10n.detailUnknownBook, route: ModalRoute.of(context)!));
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

  /// The feed's copy of a catalog book.
  core.Publication? _feedPub;

  /// The book shown: the feed's copy, then its full manifest.
  core.Publication? _activeRemotePub;

  /// What [_activeRemotePub]'s links are relative to: the feed page, then
  /// the manifest's URL once it is loaded (Python _current_base_url).
  String _baseUrl = '';

  /// The loaded publication (v2 model) and its base, for re-reading progress.
  DetailPublication? _detail;
  double? _remoteProgressionPct;
  int? _remoteProgressionPage;
  int? _remoteTotalPages;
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
    _feedPub = _activeRemotePub = pub;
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
    final detail = await loadDetailPublication(ref.read(feedLoaderProvider(auth)), pub, _baseUrl);
    if (!mounted || loading != _loading) return;
    final full = detail.pub;
    setState(() {
      if (full.metadata?.title?.isNotEmpty ?? false) {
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

  /// A catalog book's own address (the debug bar): its manifest, else its
  /// self link, else the page it came from.
  String? get _bookUrl {
    final pub = _activeRemotePub;
    if (pub == null) return _pageUrl;
    return manifestUrl(pub, _baseUrl) ?? selfBaseUrl(pub, _baseUrl);
  }

  /// A catalog book's cover: the card's, else the book's first image.
  String? get _remoteCoverUrl {
    final card = _cardCover;
    if (card != null && card.isNotEmpty) return card;
    final href = _activeRemotePub?.images?.firstOrNull?.href;
    return href == null || href.isEmpty ? null : urljoin(_baseUrl, href);
  }

  Future<void> _startDownload(
    core.Publication pub,
    Acquisition acq,
    String libraryDir,
  ) async {
    startBookDownload(
      context,
      ref,
      id: pub.identifier,
      title: pub.metadata?.title ?? 'Unknown Book',
      url: acq.url,
      // The feed's headers, as every other request (opds_http feedHeaders).
      headers: widget.feed == null ? const {} : feedHeaders(FeedAuth.fromFeed(widget.feed!)),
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
      return localReaderShelf(comics, ref.read(databaseProvider), ref.read(libraryStoreProvider),
          labelFocus: LabelFocus.parse(ref.read(settingsProvider).labelFocus));
    }
    final items = widget.catalogShelf;
    final feed = widget.feed;
    if (items == null || feed == null) return null;
    return catalogReaderShelf(items, _pageUrl,
        auth: FeedAuth.fromFeed(feed), deviceId: ref.read(settingsProvider).deviceId, seriesFirst: _seriesFirst);
  }

  /// The catalog's Label Focus is Series: its books' titles led by their
  /// series and number.
  /// The catalog's View Options for this page: what changes it (the path
  /// bar, the carousels' labels, Label Focus); not the catalog's own rows.
  void _showViewOptions(BuildContext anchor, Feed feed, {required bool pathBar}) => showViewOptions(anchor,
      pathBar: pathBar,
      cardSize: false,
      labelFocus: labelFocusOf(ref, feed),
      onLabelFocusChanged: (focus) => setLabelFocusOf(ref, feed, focus),
      opds12: feed.feedKind == kFeedKindOpds12);

  bool get _seriesFirst {
    final feed = widget.feed;
    return feed != null && seriesFirstIn(ref, feed);
  }

  /// The same reader as local comics, streaming this publication's pages.
  StreamReaderBook _streamBook(core.Publication pub, String? manifestUrl) => StreamReaderBook(
        publication: pub,
        manifestUrl: manifestUrl,
        feedUrl: _baseUrl,
        auth: FeedAuth.fromFeed(widget.feed!),
        deviceId: ref.read(settingsProvider).deviceId,
        info: _currentInfo,
        seriesFirst: _seriesFirst,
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

  Future<void> _readStream(core.Publication pub, String? manifestUrl) => _read(_streamBook(pub, manifestUrl));

  /// A carousel's book, streamed (its quick details' Read).
  void _readCarouselBook(FeedItem item, String base) {
    final feed = widget.feed;
    if (feed == null || item.rawPub == null) return;
    _read(catalogStreamBook(item, base,
        auth: FeedAuth.fromFeed(feed), deviceId: ref.read(settingsProvider).deviceId, seriesFirst: _seriesFirst));
  }

  /// Python FeedDetailView / LocalDetailView get_help_popover_*: a
  /// catalog book can be downloaded (D), a library book not.
  @override
  Widget build(BuildContext context) => ViewHelp(
        title: _openedLocal != null ? context.l10n.detailHelpTitleLibrary : context.l10n.detailHelpTitleCatalog,
        sections: [
          (
            context.l10n.detailHelpSection,
            [
              ('R / Enter', context.l10n.detailHelpRead),
              if (_openedLocal == null) ('D', context.l10n.detailHelpDownload),
              (context.l10n.keyArrows, context.l10n.detailHelpScroll),
              (context.l10n.keyPaging, context.l10n.detailHelpPage),
              ('Esc', context.l10n.detailHelpBack),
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
    final dataDirAsync = ref.watch(appDataDirProvider);
    final comicsAsync = ref.watch(comicsStreamProvider);
    final downloadTasks = ref.watch(downloadTasksProvider);
    final trail = _trail;
    // Label Focus changed in View Options: the heading and carousels follow.
    if (widget.feed case final feed?) ref.watch(feedLabelFocusProvider(feed.id));

    double s(double val) => UIConstants.s(val);

    // 1. Resolve if this comic exists locally (even if we entered via remotePublication).
    // A library comic follows its database row, so progress saved by the
    // reader shows on return (Python LocalDetailView.refresh_progress).
    Comic? activeLocalComic = _openedLocal;
    final opened = _openedLocal;
    if (opened != null) {
      activeLocalComic = comicsAsync.value?.where((c) => c.filePath == opened.filePath).firstOrNull ?? opened;
    }

    // The download Python's detail page offers: the catalog's rule
    // (FeedReconciler._find_acquisition_link), so never Borrow or Buy;
    // EPUB and MOBI too when Settings allows non-comics.
    final allowNonComics = settings.allowNonComics;
    final Acquisition? acq = _activeRemotePub == null
        ? null
        : FeedReconciler.findAcquisition(_activeRemotePub!, _baseUrl, allowNonComics: allowNonComics);

    // A catalog book's library copy: the comic downloaded from its link
    // (Python _check_for_local_copy: get_comic_by_url), as the feed gave
    // it or as the loaded book gives it. The page stays the catalog's (its
    // Read streams, with the server's progress); the copy gets its own
    // button in Download's place, and its file's size is shown.
    Comic? libraryCopy;
    if (activeLocalComic == null && _feedPub != null) {
      final urls = {
        ?FeedReconciler.findAcquisition(_feedPub!, _pageUrl, allowNonComics: allowNonComics)?.url,
        ?acq?.url,
      };
      libraryCopy = comicsAsync.value?.where((c) => urls.contains(c.sourceUrl)).firstOrNull;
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
    // A catalog book's: the loaded manifest's (merged over the feed's, as
    // the month below), so a date only in the manifest shows whole.
    final String? published = _activeRemotePub?.metadata?.published;
    final String year =
        activeLocalComic?.year ?? (published != null ? published.split('-').first : '');
    String activeTitle = 'Unknown Book';
    String subtitle = '';
    String? opdsSeriesLine;
    String? opdsSeriesName;
    String? opdsSeriesPos;
    
    if (_activeRemotePub != null) {
      final meta = _activeRemotePub!.metadata;
      activeTitle = meta?.title ?? 'Unknown Book';
      subtitle = meta?.subtitle ?? '';
      // The catalog's Label Focus is Series: the series leads, the title
      // under it.
      final lead = _seriesFirst ? seriesFirstHeading(activeTitle, subtitle, seriesOfBook(meta)) : null;
      if (lead != null) {
        activeTitle = lead.title;
        subtitle = lead.subtitle;
      } else {
        // The series line (a collection without a series) under the
        // title, unless the title already says it (as the quick details).
        final coll = seriesOfBook(meta) ?? meta?.belongsTo?.collection?.firstOrNull;
        final name = coll?.name;
        if (name != null && name.isNotEmpty && !seriesInTitle(activeTitle, name, coll!.position)) {
          opdsSeriesName = name;
          if (coll.position case final position?) opdsSeriesPos = ' #${seriesNumberText(position)}';
          opdsSeriesLine = seriesText(name, coll.position);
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
      final labels = Comicbox.generateComicLabels(meta, settings.labelFocus, unknown: context.l10n.libraryUnknownComic);
      activeTitle = labels['primary'] != null && labels['primary']!.isNotEmpty
          ? labels['primary']!
          : ref.read(libraryStoreProvider).stemOf(activeLocalComic.filePath);
      subtitle = labels['secondary'] ?? '';
    }

    // Pre-calculate streamable logic
    bool isStreamable = false;
    String? manifest;
    if (_activeRemotePub != null && widget.feed != null) {
      isStreamable = streamsPages(_activeRemotePub!);
      manifest = manifestUrl(_activeRemotePub!, _baseUrl);

      if (_activeRemotePub!.readingOrder != null &&
          _activeRemotePub!.readingOrder!.isEmpty) {
        isStreamable = false;
      }
    }

    // Read (its button, the cover and the keys): a library copy, else a
    // stream.
    final local = activeLocalComic;
    final remote = _activeRemotePub;
    final VoidCallback? readAction = local != null
        ? () => _readLocal(local)
        : (remote != null && isStreamable && widget.feed != null)
            ? () => _readStream(remote, manifest ?? remote.identifier)
            : null;

    // 2. Setup Cover Image
    Widget coverWidget;
    File? coverFile;
    if (activeLocalComic != null && dataDirAsync.value != null) {
      final coverPath = localCoverPath(dataDirAsync.value!, activeLocalComic.filePath);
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

    // Aspect ratio & clickable Read trigger mapping like Python: the cover
    // reads as Read does.
    final bool isReadable = readAction != null;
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
        onTap: readAction,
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
        progressText = context.l10n.detailFinished(total);
      } else if (current > 1) {
        progressText =
            context.l10n.detailPageOfPercent(current, total, (progressPct * 100).round());
      } else {
        progressText = context.l10n.detailPages(total);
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
          progressText = context.l10n.detailProgress((progressPct * 100).round());
        } else {
          progressText = '';
        }
      } else if (current >= total && total > 1) {
        progressText = context.l10n.detailFinished(total);
      } else if (current > 1) {
        if (progressPct != null) {
          progressText =
              context.l10n.detailPageOfPercent(current, total, (progressPct * 100).round());
        } else {
          progressText = context.l10n.detailPageOf(current, total);
        }
      } else {
        progressText = context.l10n.detailPages(total);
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

    // Python format_file_size: the file's size, else the download's, else
    // the publication's.
    final Comic? sizedFile = activeLocalComic ?? libraryCopy;
    final int? sizeBytes = sizedFile != null
        ? ref.watch(comicSizeProvider(sizedFile.filePath)).value
        : acq?.size ?? _activeRemotePub?.metadata?.numberOfBytes;
    final String? fileSizeStr = sizeBytes == null || sizeBytes <= 0 ? null : formatFileSize(sizeBytes);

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
    final DownloadTask? downloadTask = acq == null ? null : downloadTasks[_activeRemotePub!.identifier];

    // The keys' actions: Python keyPressEvent clicks Read and Download when
    // they are on. Download: a catalog book not in the library, not under
    // way or done (Read: readAction, above).
    final downloadStatus = downloadTask?.status;
    final download = acq;
    final VoidCallback? downloadAction = local == null &&
            libraryCopy == null &&
            remote != null &&
            download != null &&
            (downloadStatus == null || downloadStatus == kStatusFailed || downloadStatus == kStatusCancelled)
        ? () => _startDownload(remote, download, settings.libraryDir)
        : null;

    // 5. Build Info Column
    final roles = <String, String>{};
    final rolesOrig = <String, List<core.Contributor>>{};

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
        void addRole(String label, core.ContributorRole role) {
          final list = meta[role];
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
        
        addRole(isOpds12 ? 'Author' : 'Writer', core.ContributorRole.author);
        addRole('Artist', core.ContributorRole.artist);
        addRole('Penciller', core.ContributorRole.penciler);
        addRole('Inker', core.ContributorRole.inker);
        addRole('Colorist', core.ContributorRole.colorist);
        addRole('Letterer', core.ContributorRole.letterer);
        addRole('Cover Artist', core.ContributorRole.coverArtist);
        addRole('Editor', core.ContributorRole.editor);
        addRole('Contributor', core.ContributorRole.contributor);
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
        // The loaded manifest's (Python feed_detail: the full publication;
        // Readino's feeds carry none), else the feed's.
        _activeRemotePub?.metadata?.description ??
        _feedPub?.metadata?.description ??
        '';

    // Python add_description: HTML shown formatted; cut at TRUNC_LIMIT
    // with Show More (here HTML too, cut after converting).
    Widget summaryWidget = const SizedBox.shrink();
    // Relative links against the page the publication came from.
    final summaryRuns = descriptionRuns(summary, baseUrl: activeLocalComic == null ? _baseUrl : null);
    if (summaryRuns.isNotEmpty) {
      final bool isLong = runsLength(summaryRuns) > kDescriptionTruncLimit;
      final displayRuns = (_isSummaryExpanded || !isLong) ? summaryRuns : truncateRuns(summaryRuns);

      summaryWidget = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        // No "Summary" heading: Python shows the text alone.
        children: [
          DescriptionView(
            key: const ValueKey('detail-description'),
            runs: displayRuns,
            linkColor: colors['brand_primary']!,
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
                _isSummaryExpanded ? context.l10n.detailShowLess : context.l10n.detailShowMore,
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
      String readText = context.l10n.detailReadNow;
      final pct =
          activeLocalComic.pageCount != null && activeLocalComic.pageCount! > 0
          ? activeLocalComic.currentPage / activeLocalComic.pageCount!
          : 0.0;
      if (pct >= 0.99) {
        readText = context.l10n.detailReadAgain;
      } else if (pct > 0.01 || activeLocalComic.currentPage > 1) {
        readText = context.l10n.detailResume;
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
        String readText = context.l10n.detailReadNow;
        if (_remoteProgressionPct != null) {
          if (_remoteProgressionPct! >= 0.99) {
            readText = context.l10n.detailReadAgain;
          } else if (_remoteProgressionPct! > 0.01) {
            readText = context.l10n.detailResume;
          }
        } else if (_remoteProgressionPage != null &&
            _remoteProgressionPage! > 1) {
          readText = context.l10n.detailResume;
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
              _readStream(pub, manifest ?? pub.identifier);
            },
          ),
        );
      } else {
        actionButtons.add(_unavailableAction(context.l10n.detailReadNow, 'book', s, colors));
      }

      if (libraryCopy case final copy?) {
        // Already downloaded: read that file (offline; its progress is the
        // library's) rather than download it again.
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
            icon: AppIcon('library', size: s(18.0)),
            label: Text(context.l10n.detailReadLibraryCopy),
            onPressed: () => _readLocal(copy),
          ),
        );
      } else if (acq != null) {
        actionButtons.add(
          _buildRemoteDownloadActions(
            downloadTask,
            pub,
            acq,
            settings.libraryDir,
            s,
            colors,
          ),
        );
      } else {
        actionButtons.add(_unavailableAction(context.l10n.detailDownload, 'download', s, colors));
      }
    }

    // Python feed_detail: why a catalog book's buttons are greyed out.
    final acquisitionNotes = activeLocalComic != null || remote == null
        ? const <String>[]
        : [
            if (!isStreamable) context.l10n.detailStreamingUnavailable,
            ?FeedReconciler.acquisitionNote(remote),
          ];

    // Metadata Key-Value helper rows
    Widget metadataRow(String label, String value, {bool mono = false}) {
      if (value.trim().isEmpty) return const SizedBox.shrink();
      final valueStyle = TextStyle(fontSize: s(13.0), color: colors['content_primary']);
      return Padding(
        padding: EdgeInsets.symmetric(vertical: s(4.0)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: s(100.0),
              child: Text(
                context.l10n.labelColon(label),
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
                style: mono ? monoText(valueStyle) : valueStyle,
              ),
            ),
          ],
        ),
      );
    }

    Widget clickableMetadataRow(String label, List<core.Contributor> contributors) {
      if (contributors.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.symmetric(vertical: s(4.0)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: s(100.0),
              child: Text(
                context.l10n.labelColon(label),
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
                children: [
                  for (final c in contributors) _catalogBadge(c.name, _catalogHref(c.links), colors, s),
                ],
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
        if (activeLocalComic?.publisher?.isNotEmpty == true || _activeRemotePub?.metadata?[core.ContributorRole.publisher]?.isNotEmpty == true || pubDate.isNotEmpty) ...[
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
              else
                for (final p in _activeRemotePub?.metadata?[core.ContributorRole.publisher] ?? const <core.Contributor>[])
                  _catalogBadge(p.name, _catalogHref(p.links), colors, s),
                
              if (pubDate.isNotEmpty)
                Text(
                  ((activeLocalComic?.publisher?.isNotEmpty == true || _activeRemotePub?.metadata?[core.ContributorRole.publisher]?.isNotEmpty == true) ? ' • ' : '') + pubDate,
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
        // TV: the focus starts on these (Read first), not on a link above.
        TvStart(child: Wrap(spacing: s(12.0), runSpacing: s(8.0), children: actionButtons)),
        if (acquisitionNotes.isNotEmpty) ...[
          SizedBox(height: s(kAcquisitionNoteGap)),
          Text(
            context.l10n.detailNote(acquisitionNotes.join(kAcquisitionNoteSeparator)),
            key: const ValueKey('acquisition-note'),
            style: TextStyle(
              fontSize: UIConstants.fontSizeBadge,
              fontStyle: FontStyle.italic,
              color: colors['content_secondary'],
            ),
          ),
        ],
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
                    return clickableMetadataRow(creditRole(context.l10n, label), contributors);
                  }
                }

                return metadataRow(creditRole(context.l10n, label), value);
              },
            ),
          ],
        _buildGenreRow(activeLocalComic, colors, s),
        _buildWebLinksRow(activeLocalComic, colors, s),

        if (activeLocalComic != null) ...[
          metadataRow(context.l10n.detailFilePath, ref.read(libraryStoreProvider).displayPathOfComic(activeLocalComic.filePath, appStorage: appStorageName(context.l10n)), mono: true),
        ],
        SizedBox(height: s(16.0)),
        summaryWidget,
      ],
    );

    return PageKeys(
          scroll: _scroll,
          tv: ref.watch(appModeProvider) == AppMode.tv,
          // A catalog book's Read is live only once its full record says so.
          ready: _activeRemotePub == null || widget.feed == null || !_isEnrichingMetadata,
          keys: {
            LogicalKeyboardKey.keyR: readAction,
            // Enter (not in TV mode: there a remote's Select is the
            // focused button's, and Read only Read's).
            if (ref.watch(appModeProvider) != AppMode.tv)
              for (final key in kTvActivateKeys) key: readAction,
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
                              (start, from) => catalogPageRoute(widget.feed!, start, kStartCrumbTitle, from, refresh: true),
                            ),
                          )
                        : Text(context.l10n.detailBookDetails),
                    elevation: 0,
                    leading: IconButton(
                      icon: Icon(getIconData('back')),
                      onPressed: _goBack,
                    ),
                    actions: [
                      ?feedSpaceSearchAction(context),
                      const DownloadsButton(),
                      if (widget.feed case final feed?)
                        // Last, as the catalog's: its panel drops flush with the window's edge.
                        Builder(
                          builder: (anchor) => IconButton(
                            tooltip: context.l10n.browserViewOptions,
                            icon: const AppIcon('sliders'),
                            onPressed: () => _showViewOptions(anchor, feed, pathBar: trail != null),
                          ),
                        ),
                    ],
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
                                    title: s.name,
                                    url: urljoin(_baseUrl, l.href),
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
                                    title: c.name,
                                    url: urljoin(_baseUrl, l.href),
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
                                title: link.title ?? context.l10n.detailRelated,
                                url: urljoin(_baseUrl, link.href),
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
        if (showBreadcrumbs(ref)) BreadcrumbBar(crumbs: trail.crumbs, colors: colors),
        DebugBar(position: trail.crumbs.length, urls: [
          (label: kDebugBookLabel, url: _bookUrl),
          (label: kDebugCoverLabel, url: _remoteCoverUrl),
        ]),
        Expanded(child: body),
      ]),
    );
  }

  /// A catalog book's action it can't take, greyed out (Python's disabled
  /// Read Now / Download); the note under the buttons says why.
  Widget _unavailableAction(String label, String icon, double Function(double) s, Map<String, Color> colors) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        minimumSize: Size(s(150.0), s(40.0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(6.0))),
      ),
      icon: AppIcon(icon, size: s(18.0)),
      label: Text(label),
      onPressed: null,
    );
  }

  Widget _buildRemoteDownloadActions(
    DownloadTask? task,
    core.Publication pub,
    Acquisition acq,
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
        label: Text(context.l10n.detailDownload),
        onPressed: () => _startDownload(pub, acq, libraryDir),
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
              child: Text(context.l10n.detailPending, style: TextStyle(fontSize: s(13.0))),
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
                      context.l10n.detailDownloading,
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
                      context.l10n.commonCancel,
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
          label: Text(context.l10n.detailDownloaded),
          onPressed: null,
        );
      case kStatusFailed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.detailFailed(task.error ?? context.l10n.detailUnknownError),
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
              label: Text(context.l10n.detailRetryDownload),
              onPressed: () => _startDownload(pub, acq, libraryDir),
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
          label: Text(context.l10n.detailDownload),
          onPressed: () => _startDownload(pub, acq, libraryDir),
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
    // Python feed_detail: the identifier first when it is a web address,
    // then the alternate / related web pages. Not when the identifier is
    // the publication's self link (its feed entry or manifest, not a web
    // page): Ubooquity's bare ids ("12985") become one, resolved against
    // the feed, so Python shows a link to XML.
    final id = _activeRemotePub?.metadata?.identifier;
    final idIsSelf = _activeRemotePub?.links?.any((l) => l.hasRel('self') && l.href == id) ?? false;
    final remoteLinks = [
      if (id != null && !idIsSelf && (id.startsWith('http://') || id.startsWith('https://')))
        core.Link(href: id, type: 'text/html', rel: 'alternate'),
      ...?_activeRemotePub?.links,
    ];
    for (final link in remoteLinks) {
      if (link.href == null || link.type != 'text/html') continue;
      if (!link.hasRel('alternate') && !link.hasRel('related')) continue;
      // Python: urljoin(base_url, link.href).
      final resolvedUrl = urljoin(_baseUrl, link.href);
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
    return results;
  }

  /// A credit, publisher, subject or link pill (Python Badge).
  Widget _buildBadge(
    String label, {
    VoidCallback? onTap,
    required Map<String, Color> colors,
    required double Function(double) s,
  }) =>
      MetaBadge(label, onTap: onTap, colors: colors, focusable: ref.watch(appModeProvider) == AppMode.tv);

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
                context.l10n.labelColon(context.l10n.detailGenre),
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
          subjectBadges.add(_catalogBadge(remoteSubj, null, colors, s));
        }
      } else if (remoteSubj is List) {
        for (final item in remoteSubj) {
          if (item is String && item.isNotEmpty) {
            subjectBadges.add(_catalogBadge(item, null, colors, s));
          } else if (item is Map && item.containsKey('name')) {
            final name = item['name'] as String?;
            final href = _catalogHref(asList(item['links'], core.Link.fromJson));
            if (name != null && name.isNotEmpty) {
              subjectBadges.add(_catalogBadge(name, href, colors, s));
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
                context.l10n.labelColon(context.l10n.detailSubjects),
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

  /// A credit's, publisher's or subject's catalog link: its first link of
  /// an OPDS type.
  static String? _catalogHref(List<core.Link>? links) {
    for (final l in links ?? const <core.Link>[]) {
      if ((l.type ?? '').contains('opds')) return l.href;
    }
    return null;
  }

  /// A credit, publisher or subject pill: with [href], it opens that
  /// catalog page, titled [name].
  Widget _catalogBadge(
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
              final url = urljoin(_baseUrl, href);
              if (widget.onNavigateToUrl != null) {
                widget.onNavigateToUrl!(url, name);
              } else {
                openCatalogPage(context, widget.feed!, url, name, _trail);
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
              context.l10n.labelColon(context.l10n.detailLinks),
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
