// A catalog book's quick details: right-click a card (a long press on a
// touch screen; Menu or Shift+F10 on the keyboard cursor's card). Its
// details beside the card, filled in from the book's manifest once that
// has loaded, with Details, Select and Download (the browser), or Details,
// Read and Download (the detail page's carousels: Python
// FeedDetailView._on_mini_detail_requested).
//
// port: views/feed_browser.py (_show_mini_detail, _on_mini_detail_download),
//       ui/view_helpers.py (ViewportHelper.enrich_popover_for_item,
//       trigger_manifest_enrichment, position_popover)

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../core/feed/feed_page.dart';
import '../../core/feed/feed_reconciler.dart';
import '../../core/feed/publication_detail.dart';
import '../../core/metadata/publication_summary.dart';
import '../../core/opds/models.dart';
import '../../data/opds/feed_loader.dart';
import '../../data/images/cover_cache.dart';
import '../../utils/logger.dart';
import '../components/mini_detail_popover.dart';
import '../style/ui_constants.dart';
import 'cover_image.dart';

final _log = getLogger('net');

/// Whether [item] has quick details (Python: books, not folders).
bool hasQuickDetails(FeedItem? item) => item != null && item.type != ItemType.folder && item.rawPub != null;

/// Shows [item]'s quick details beside [target] (the card, a global rect).
/// [baseUrl]: the page its links are relative to. [onDownload] gets the
/// best download link, which the manifest may change. Without [onSelect]
/// there is no Select; [onRead] adds Read. Without [onDetails] the
/// Details button is disabled (Python: nothing to open). [selected]: the
/// book is selected (Select greyed); [bulk]: with others, so Download
/// takes them all and a line says how many. Given [covers], the book's
/// cover too, on a window with room for it ([coverPopoverFits]).
Future<void> showQuickDetails({
  required BuildContext context,
  required Rect target,
  required FeedItem item,
  required String baseUrl,
  required FeedLoader loader,
  required Map<String, Color> colors,
  CoverCache? covers,
  required VoidCallback? onDetails,
  VoidCallback? onSelect,
  VoidCallback? onRead,
  required void Function(String url) onDownload,
  bool allowNonComics = false,
  bool selected = false,
  SelectionBulk? bulk,
  bool tv = false,
  bool seriesFirst = false,
}) {
  final s = UIConstants.scale(1.0);
  final coverUrl = item.coverUrl;
  final withCover = covers != null &&
      coverUrl != null &&
      coverUrl.isNotEmpty &&
      coverPopoverFits(MediaQuery.sizeOf(context).width);
  return showAnchoredPopover(
    context: context,
    target: target,
    width: ((withCover ? kPopoverWidthWithCover : kPopoverWidth) + kPopoverArrowWidth) * s,
    height: kPopoverHeight * s,
    builder: (context, arrowSide, arrowPos, close) => QuickDetails(
      item: item,
      baseUrl: baseUrl,
      loader: loader,
      colors: colors,
      arrowSide: arrowSide,
      arrowPos: arrowPos,
      close: close,
      onDetails: onDetails,
      onSelect: onSelect,
      onRead: onRead,
      onDownload: onDownload,
      allowNonComics: allowNonComics,
      selected: selected,
      bulk: bulk,
      tv: tv,
      seriesFirst: seriesFirst,
      cover: withCover
          ? CoverImage(
              url: coverUrl,
              cache: covers,
              displayWidth: kPopoverCoverWidth * s,
              placeholder: const SizedBox.shrink(),
            )
          : null,
    ),
  );
}

/// A selection a popover's item is in, with others: how many, and its
/// bulk action.
typedef SelectionBulk = ({int count, VoidCallback download});

class QuickDetails extends StatefulWidget {
  final FeedItem item;
  final String baseUrl;
  final FeedLoader loader;
  final Map<String, Color> colors;
  final String arrowSide;
  final double arrowPos;
  final VoidCallback close;
  final VoidCallback? onDetails;

  /// Python do_select: select mode on, with this book selected (none on
  /// the detail page).
  final VoidCallback? onSelect;

  /// Python on_read: read it (the detail page's carousels, a book that
  /// streams).
  final VoidCallback? onRead;
  final void Function(String url) onDownload;

  /// Settings > Misc.: EPUB and MOBI count as downloads (Python
  /// trigger_manifest_enrichment allow_non_comics).
  final bool allowNonComics;

  /// Already selected: Select greyed.
  final bool selected;

  /// Selected with others: Download takes them all.
  final SelectionBulk? bulk;

  /// TV mode: worked by a remote's D-pad (see MiniDetailPopover.tv).
  final bool tv;

  /// The catalog's Label Focus is Series ([seriesFirstHeading]).
  final bool seriesFirst;

  /// The book's cover beside the details; none without.
  final Widget? cover;

  const QuickDetails({
    super.key,
    required this.item,
    required this.baseUrl,
    required this.loader,
    required this.colors,
    required this.arrowSide,
    required this.arrowPos,
    required this.close,
    required this.onDetails,
    this.onSelect,
    this.onRead,
    required this.onDownload,
    this.allowNonComics = false,
    this.selected = false,
    this.bulk,
    this.tv = false,
    this.seriesFirst = false,
    this.cover,
  });

  @override
  State<QuickDetails> createState() => _QuickDetailsState();
}

class _QuickDetailsState extends State<QuickDetails> {
  late Publication _pub = widget.item.rawPub!;
  late String? _download = widget.item.downloadUrl;

  /// What the shown publication's links are relative to: the page, then
  /// the manifest once loaded.
  late String _base = widget.baseUrl;

  /// The manifest is being fetched (Python popover.set_loading).
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _enrich();
  }

  /// Python trigger_manifest_enrichment: the manifest's fuller metadata,
  /// and its download link when it has one.
  Future<void> _enrich() async {
    final url = manifestUrl(_pub, widget.baseUrl);
    if (url == null) return;
    // From initState: shown by the first build.
    _loading = true;
    try {
      final full = mergeManifest(_pub, await widget.loader.getPublication(url));
      if (!mounted) return;
      setState(() {
        _pub = full;
        _base = url;
        _download = FeedReconciler.findAcquisition(full, url, allowNonComics: widget.allowNonComics)?.url ?? _download;
      });
    } catch (e) {
      _log.fine('Quick details: loading $url failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = formatOpdsPublication(_pub);
    // Series first: the series line becomes the title.
    final lead = widget.seriesFirst
        ? seriesFirstHeading('${data['title'] ?? ''}', data['subtitle'] as String?, seriesOfBook(_pub.metadata))
        : null;
    if (lead != null) data['series'] = null;
    final download = _download;
    return miniDetailFromData(
      data,
      colors: widget.colors,
      // Python: no cover in the browser's popover; here where there's room.
      showCover: widget.cover != null,
      cover: widget.cover,
      descriptionBaseUrl: _base,
      loading: _loading,
      title: lead?.title ?? data['title'] as String?,
      subtitle: lead?.subtitle ?? data['subtitle'] as String?,
      arrowSide: widget.arrowSide,
      arrowPos: widget.arrowPos,
      actions: closingActions([
        PopoverAction(
          iconName: 'eye',
          tooltip: context.l10n.commonDetails,
          enabled: widget.onDetails != null,
          onPressed: () => widget.onDetails?.call(),
        ),
        if (widget.onSelect case final select?)
          PopoverAction(iconName: 'select', tooltip: context.l10n.commonSelect, enabled: !widget.selected, onPressed: select),
        if (widget.onRead case final read?) PopoverAction(iconName: 'book', tooltip: context.l10n.commonRead, onPressed: read),
        if (widget.bulk case final bulk?)
          PopoverAction(iconName: 'download', tooltip: context.l10n.detailDownload, onPressed: bulk.download)
        else
          PopoverAction(
            iconName: 'download',
            tooltip: context.l10n.detailDownload,
            enabled: download != null,
            onPressed: () => widget.onDownload(download!),
          ),
      ], widget.close),
      tv: widget.tv,
      actionsNote: switch (widget.bulk) {
        final bulk? => context.l10n.popoverAppliesToSelected(bulk.count),
        null => null,
      },
    );
  }
}
