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
import 'comic_reader_view.dart';
import 'feed_reader_view.dart';
import '../../data/local/comicbox.dart';

class ComicDetailView extends ConsumerStatefulWidget {
  final Comic? localComic;
  final Publication? remotePublication;
  final String? coverUrl;
  final Feed? feed;

  const ComicDetailView({
    super.key,
    this.localComic,
    this.remotePublication,
    this.coverUrl,
    this.feed,
  });

  @override
  ConsumerState<ComicDetailView> createState() => _ComicDetailViewState();
}

class _ComicDetailViewState extends ConsumerState<ComicDetailView> {
  bool _isSummaryExpanded = false;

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
        isAcq = rel.startsWith('http://opds-spec.org/acquisition') || rel == 'http://vaemendis.net/opds-pse/stream';
      } else if (rel is List) {
        isAcq = rel.any((r) => r.toString().startsWith('http://opds-spec.org/acquisition') || r.toString() == 'http://vaemendis.net/opds-pse/stream');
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

  Future<void> _startDownload(Publication pub, Link acqLink, String libraryDir) async {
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
        content: Text('Started download of "${pub.metadata?.title ?? 'Unknown Book'}"'),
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
        content: Text('Deleted "${comic.title ?? p.basenameWithoutExtension(comic.filePath)}"'),
        duration: const Duration(seconds: 2),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    final settings = ref.watch(settingsProvider);
    final docsDirAsync = ref.watch(appDocumentsDirProvider);
    final comicsAsync = ref.watch(comicsStreamProvider);
    final downloadTasks = ref.watch(downloadTasksProvider);

    double s(double val) => UIConstants.s(val);

    // 1. Resolve if this comic exists locally (even if we entered via remotePublication)
    Comic? activeLocalComic = widget.localComic;

    if (activeLocalComic == null && widget.remotePublication != null && comicsAsync.value != null) {
      final remoteTitleNorm = (widget.remotePublication?.metadata?.title ?? 'Unknown Book').toLowerCase().trim();
      for (final local in comicsAsync.value!) {
        if (local.title?.toLowerCase().trim() == remoteTitleNorm) {
          activeLocalComic = local;
          break;
        }
      }
    }

    final String series = activeLocalComic?.series ?? widget.remotePublication?.metadata?.belongsTo?.series?.first.name ?? '';
    final String issue = activeLocalComic?.issue ?? widget.remotePublication?.metadata?.belongsTo?.series?.first.position?.toString() ?? '';
    final String volume = activeLocalComic?.volume ?? '';
    final String year = activeLocalComic?.year ?? (widget.remotePublication?.metadata?.published != null ? widget.remotePublication!.metadata!.published!.split('-').first : '');
    final String title = activeLocalComic?.title ?? widget.remotePublication?.metadata?.title ?? '';

    final meta = {
      'title': title,
      'series': series,
      'issue': issue,
      'volume': volume,
      'year': year,
    };
    final labels = Comicbox.generateComicLabels(meta, settings.labelFocus);
    final String activeTitle = labels['primary'] != null && labels['primary']!.isNotEmpty
        ? labels['primary']!
        : (activeLocalComic != null ? p.basenameWithoutExtension(activeLocalComic.filePath) : 'Unknown Book');
    final String subtitle = labels['secondary'] ?? '';

    // 2. Setup Cover Image
    Widget coverWidget;
    File? coverFile;
    if (activeLocalComic != null && docsDirAsync.value != null) {
      final coverPath = _getCoverPath(docsDirAsync.value!, activeLocalComic.filePath);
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
          child: Icon(getIconData('book'), color: colors['content_secondary'], size: s(48.0)),
        ),
      );
    } else if (widget.remotePublication?.images != null && widget.remotePublication!.images!.isNotEmpty) {
      final firstImage = widget.remotePublication!.images!.first.href;
      coverWidget = Image.network(
        firstImage ?? '',
        headers: _getHeaders(),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Center(
          child: Icon(getIconData('book'), color: colors['content_secondary'], size: s(48.0)),
        ),
      );
    } else {
      coverWidget = Center(
        child: Icon(getIconData('book'), color: colors['content_secondary'], size: s(48.0)),
      );
    }

    // Aspect ratio & clickable Read trigger mapping like Python
    final bool isReadable = activeLocalComic != null;
    Widget coverBlock = Container(
      width: s(200.0),
      height: s(300.0),
      decoration: BoxDecoration(
        color: colors['bg_item_hover'],
        borderRadius: BorderRadius.circular(s(6.0)),
        border: Border.all(
          color: colors['card_border']!,
          width: s(1.0),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: GestureDetector(
        onTap: isReadable
            ? () {
                Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute(
                    builder: (context) => ComicReaderView(comic: activeLocalComic!),
                  ),
                );
              }
            : null,
        child: MouseRegion(
          cursor: isReadable ? SystemMouseCursors.click : SystemMouseCursors.basic,
          child: coverWidget,
        ),
      ),
    );

    // 3. Page Progression or Download Progress Bar
    Widget progressSection = const SizedBox.shrink();
    if (activeLocalComic != null && activeLocalComic.pageCount != null && activeLocalComic.pageCount! > 0) {
      final progressPct = activeLocalComic.currentPage / activeLocalComic.pageCount!;
      progressSection = Padding(
        padding: EdgeInsets.only(top: s(8.0)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(s(2.0)),
              child: LinearProgressIndicator(
                value: progressPct,
                backgroundColor: colors['bg_item_hover'],
                color: progressPct >= 0.99 ? colors['status_success'] : colors['brand_primary'],
                minHeight: s(6.0),
              ),
            ),
            SizedBox(height: s(6.0)),
            Text(
              'Progress: ${activeLocalComic.currentPage} / ${activeLocalComic.pageCount} pages (${(progressPct * 100).toStringAsFixed(0)}%)',
              style: TextStyle(
                fontSize: s(12.0),
                fontWeight: FontWeight.bold,
                color: colors['content_primary'],
              ),
            ),
          ],
        ),
      );
    }

    // 4. Resolve Remote Action Elements
    Link? acqLink;
    DownloadTask? downloadTask;
    if (widget.remotePublication != null) {
      acqLink = _getAcquisitionLink(widget.remotePublication!);
      if (acqLink != null) {
        downloadTask = downloadTasks[widget.remotePublication!.identifier];
      }
    }

    // 5. Build Info Column
    final roles = <String, String>{};

    if (activeLocalComic != null) {
      if (activeLocalComic.writer?.isNotEmpty == true) roles['Writer'] = activeLocalComic.writer!;
      if (activeLocalComic.penciller?.isNotEmpty == true) roles['Penciller'] = activeLocalComic.penciller!;
      if (activeLocalComic.inker?.isNotEmpty == true) roles['Inker'] = activeLocalComic.inker!;
      if (activeLocalComic.colorist?.isNotEmpty == true) roles['Colorist'] = activeLocalComic.colorist!;
      if (activeLocalComic.letterer?.isNotEmpty == true) roles['Letterer'] = activeLocalComic.letterer!;
      if (activeLocalComic.editor?.isNotEmpty == true) roles['Editor'] = activeLocalComic.editor!;
      if (activeLocalComic.coverArtist?.isNotEmpty == true) roles['Cover Artist'] = activeLocalComic.coverArtist!;
    } else if (widget.remotePublication != null) {
      final meta = widget.remotePublication!.metadata;
      if (meta != null) {
        String joinCreds(List<Contributor>? list) => list?.map((c) => c.name).join(', ') ?? '';
        
        final w = joinCreds(meta.authors);
        if (w.isNotEmpty) roles['Writer'] = w;
        
        final p = joinCreds(meta.artists);
        if (p.isNotEmpty) roles['Penciller'] = p;
        
        final i = joinCreds(meta.inkers);
        if (i.isNotEmpty) roles['Inker'] = i;
        
        final c = joinCreds(meta.colorists);
        if (c.isNotEmpty) roles['Colorist'] = c;
        
        final l = joinCreds(meta.letterers);
        if (l.isNotEmpty) roles['Letterer'] = l;
        
        final e = joinCreds(meta.editors);
        if (e.isNotEmpty) roles['Editor'] = e;
        
        final ca = joinCreds(meta.contributors);
        if (ca.isNotEmpty) roles['Contributor'] = ca;
      }
    }

    final artistCredits = Comicbox.formatArtistCredits(roles);
    final String publisherVal = activeLocalComic?.publisher ?? widget.remotePublication?.metadata?.publishers?.map((p) => p.name).join(', ') ?? '';
    final String month = activeLocalComic?.month ?? '';
    final String pubDate = Comicbox.formatPublicationDate(month, year);

    final String summary = activeLocalComic?.summary ?? widget.remotePublication?.metadata?.description ?? '';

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
      actionButtons.add(
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: colors['brand_primary'],
            foregroundColor: colors['text_on_accent'],
            minimumSize: Size(s(150.0), s(40.0)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(6.0))),
          ),
          icon: Icon(getIconData('book'), size: s(18.0)),
          label: const Text('Read'),
          onPressed: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (context) => ComicReaderView(comic: activeLocalComic!),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(6.0))),
          ),
          icon: Icon(getIconData('action_delete'), size: s(18.0)),
          label: const Text('Delete'),
          onPressed: () => _deleteLocalComic(activeLocalComic!),
        ),
      );
    } else if (widget.remotePublication != null) {
      final pub = widget.remotePublication!;
      bool isStreamable = false;
      String? manifestUrl;
      if (widget.feed != null) {
        final links = pub.links ?? [];
        final hasDivinaLink = links.any((l) => l.type == 'application/divina+json');
        isStreamable = pub.isDivina || hasDivinaLink;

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

        if (pub.readingOrder != null && pub.readingOrder!.isEmpty) {
          isStreamable = false;
        }
      }

      if (isStreamable && widget.feed != null) {
        actionButtons.add(
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors['brand_primary'],
              foregroundColor: colors['text_on_accent'],
              minimumSize: Size(s(150.0), s(40.0)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(6.0))),
            ),
            icon: Icon(getIconData('book'), size: s(18.0)),
            label: const Text('Read'),
            onPressed: () {
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (context) => FeedReaderView(
                    publication: pub,
                    feed: widget.feed!,
                    manifestUrl: manifestUrl ?? pub.id,
                  ),
                ),
              );
            },
          ),
        );
        actionButtons.add(SizedBox(width: s(12.0)));
      }

      if (acqLink != null) {
        actionButtons.add(_buildRemoteDownloadActions(downloadTask, pub, acqLink, settings.libraryDir, s, colors));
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
        if (publisherVal.isNotEmpty || pubDate.isNotEmpty) ...[
          SizedBox(height: s(4.0)),
          Text(
            [
              if (publisherVal.isNotEmpty) publisherVal,
              if (pubDate.isNotEmpty) pubDate,
            ].join(' • '),
            style: TextStyle(
              fontSize: s(14.0),
              color: colors['content_secondary'],
            ),
          ),
        ],
        SizedBox(height: s(16.0)),
        for (final cred in artistCredits)
          if (cred.contains(':')) ...[
            metadataRow(
              cred.split(':').first.trim(),
              cred.split(':').sublist(1).join(':').trim(),
            ),
          ],
        _buildGenreRow(activeLocalComic, colors, s),
        _buildWebLinksRow(activeLocalComic, colors, s),

        if (activeLocalComic != null) ...[
          metadataRow('File Path', activeLocalComic.filePath),
        ],
        SizedBox(height: s(16.0)),
        summaryWidget,
        SizedBox(height: s(24.0)),
        Row(
          children: actionButtons,
        ),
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
              Navigator.of(context).pop();
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: colors['bg_main'],
            appBar: AppBar(
        title: const Text('Book Details'),
        elevation: 0,
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: Container(
          constraints: BoxConstraints(maxWidth: s(800.0)),
          padding: EdgeInsets.all(s(20.0)),
          child: SingleChildScrollView(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 550.0) {
                  // Desktop/Wide View: Left Cover, Right Details
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          coverBlock,
                          SizedBox(width: s(200.0), child: progressSection),
                        ],
                      ),
                      SizedBox(width: s(24.0)),
                      Expanded(
                        child: mainInfoColumn,
                      ),
                    ],
                  );
                } else {
                  // Mobile/Narrow View: Stacked details
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: coverBlock),
                      progressSection,
                      SizedBox(height: s(20.0)),
                      mainInfoColumn,
                    ],
                  );
                }
              },
            ),
          ),
        ),
      ),
    ))));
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(6.0))),
        ),
        icon: Icon(getIconData('download'), size: s(18.0)),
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(6.0))),
              ),
              child: Text('Pending...', style: TextStyle(fontSize: s(13.0))),
            ),
            SizedBox(width: s(8.0)),
            IconButton(
              icon: Icon(Icons.cancel, color: colors['status_danger'], size: s(22.0)),
              onPressed: () => ref.read(downloadManagerProvider).cancelDownload(pub.identifier),
            )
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
                    style: TextStyle(fontSize: s(12.0), fontWeight: FontWeight.bold, color: colors['content_primary']),
                  ),
                ],
              ),
              SizedBox(height: s(8.0)),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Downloading...',
                      style: TextStyle(fontSize: s(12.0), color: colors['content_secondary']),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref.read(downloadManagerProvider).cancelDownload(pub.identifier),
                    child: Text(
                      'Cancel',
                      style: TextStyle(color: colors['status_danger'], fontSize: s(13.0)),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(6.0))),
          ),
          icon: Icon(getIconData('check'), size: s(18.0)),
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
              style: TextStyle(color: colors['status_danger'], fontSize: s(12.0)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: s(6.0)),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors['brand_primary'],
                foregroundColor: colors['text_on_accent'],
                minimumSize: Size(s(150.0), s(40.0)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(6.0))),
              ),
              icon: Icon(getIconData('download'), size: s(18.0)),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(6.0))),
          ),
          icon: Icon(getIconData('download'), size: s(18.0)),
          label: const Text('Download'),
          onPressed: () => _startDownload(pub, acqLink, libraryDir),
        );
    }
  }

  List<String> _getGenres(Comic? activeLocalComic) {
    final List<String> genres = [];
    if (activeLocalComic?.genre != null && activeLocalComic!.genre!.isNotEmpty) {
      genres.addAll(
        activeLocalComic.genre!
            .split(RegExp(r'[,;]'))
            .map((g) => g.trim())
            .where((g) => g.isNotEmpty),
      );
    }
    final remoteSubj = widget.remotePublication?.metadata?.subject;
    if (remoteSubj != null) {
      if (remoteSubj is String) {
        if (remoteSubj.isNotEmpty) {
          genres.add(remoteSubj);
        }
      } else if (remoteSubj is List) {
        for (final item in remoteSubj) {
          if (item is String && item.isNotEmpty) {
            genres.add(item);
          } else if (item is Map && item.containsKey('name')) {
            final name = item['name'] as String?;
            if (name != null && name.isNotEmpty) {
              genres.add(name);
            }
          } else if (item != null) {
            genres.add(item.toString());
          }
        }
      }
    }
    final seen = <String>{};
    return genres.where((g) => seen.add(g.toLowerCase())).toList();
  }

  List<Map<String, String>> _getWebLinks(Comic? activeLocalComic) {
    final List<Map<String, String>> results = [];
    final webField = activeLocalComic?.web;
    if (webField != null && webField.isNotEmpty) {
      final urls = webField.split(',').map((u) => u.trim()).where((u) => u.isNotEmpty);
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

  Widget _buildBadge(String label, {VoidCallback? onTap, required Map<String, Color> colors, required double Function(double) s}) {
    final content = Container(
      padding: EdgeInsets.symmetric(horizontal: s(10.0), vertical: s(4.0)),
      decoration: BoxDecoration(
        color: onTap != null ? colors['brand_primary']!.withOpacity(0.15) : colors['bg_item_hover'],
        borderRadius: BorderRadius.circular(s(4.0)),
        border: Border.all(
          color: onTap != null ? colors['brand_primary']! : colors['layout_divider']!,
          width: s(1.0),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: s(12.0),
          color: onTap != null ? colors['brand_primary'] : colors['content_primary'],
          fontWeight: FontWeight.w500,
        ),
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(s(4.0)),
        child: content,
      );
    }
    return content;
  }

  Widget _buildGenreRow(Comic? activeLocalComic, Map<String, Color> colors, double Function(double) s) {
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
              children: genresList.map((g) => _buildBadge(g, colors: colors, s: s)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebLinksRow(Comic? activeLocalComic, Map<String, Color> colors, double Function(double) s) {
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
              children: webLinks.map((wl) => _buildBadge(
                wl['title']!,
                onTap: () => _launchUrl(wl['url']!),
                colors: colors,
                s: s,
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

