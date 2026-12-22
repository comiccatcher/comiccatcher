// Loads what a book's detail page shows: the full publication and the
// reader's progress on the server.
//
// port: ui/views/feed_detail.py (load_publication, _fetch_full_metadata,
//       _fetch_progression)

import '../../core/feed/publication_detail.dart';
import '../../core/opds/models.dart';
import '../api/progression_sync.dart';
import '../opds/feed_loader.dart';
import '../../utils/logger.dart';

final _log = getLogger('net');

/// A publication and the URL its links are relative to.
class DetailPublication {
  final Publication pub;
  final String baseUrl;
  const DetailPublication(this.pub, this.baseUrl);
}

/// Python load_publication / _fetch_full_metadata: [pub] as shown in a feed
/// at [baseUrl], upgraded with its manifest when it has no reading order.
/// After an upgrade its links are relative to the manifest. Never throws:
/// on failure the feed's copy is shown.
Future<DetailPublication> loadDetailPublication(
  FeedLoader loader,
  Publication pub,
  String baseUrl, {
  bool forceRefresh = false,
}) async {
  if (!needsManifest(pub) && !forceRefresh) return DetailPublication(pub, selfBaseUrl(pub, baseUrl));
  final url = manifestUrl(pub, baseUrl);
  if (url == null) return DetailPublication(pub, baseUrl);
  try {
    final full = await loader.getPublication(url, forceRefresh: forceRefresh);
    return DetailPublication(mergeManifest(pub, full), url);
  } catch (e) {
    _log.warning('Upgrading metadata from $url failed: $e');
    return DetailPublication(pub, baseUrl);
  }
}

/// Where the reader is in a book on the server: a fraction read and, when
/// the server gives it, the page (1-based).
class DetailProgression {
  final double? fraction;
  final int? position;
  const DetailProgression(this.fraction, this.position);
}

/// Python _fetch_progression: the server's progress for [pub] (links
/// relative to [baseUrl]), or null when it has none.
Future<DetailProgression?> loadDetailProgression(ProgressionSync sync, Publication pub, String baseUrl) async {
  final url = progressionUrl(pub, baseUrl);
  if (url == null) return null;
  final data = await sync.getProgression(url, const {});
  if (data == null) return null;
  final loc = ProgressionSync.extractLocations(data);
  return DetailProgression(loc.key, loc.value);
}
