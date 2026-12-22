// What a book's detail page shows: the feed's copy of the publication,
// upgraded with its full manifest when the feed's copy is partial.
//
// port: ui/views/feed_detail.py (load_publication, _fetch_full_metadata,
//       _fetch_progression)

import '../opds/models.dart';
import '../util/url.dart';

/// Python _fetch_full_metadata: link types that point to a full manifest.
const List<String> kManifestTypes = [
  'application/webpub+json',
  'application/divina+json',
  'application/opds-publication+json',
];

/// Python _fetch_progression: link relations for reading progression.
const Set<String> kDetailProgressionRels = {
  'http://www.cantook.com/api/progression',
  'http://readium.org/rel/progression',
  'http://readium.org/progression',
  'http://opds-spec.org/rel/progression',
  'http://opds-spec.org/progression',
};

/// Python load_publication: a publication without a reading order is a
/// summary; its manifest is fetched for the full details.
bool needsManifest(Publication pub) => pub.readingOrder?.isEmpty ?? true;

/// The publication's manifest link, resolved against [baseUrl], or null.
String? manifestUrl(Publication pub, String baseUrl) {
  for (final l in pub.links ?? const <Link>[]) {
    if (kManifestTypes.contains(l.type) && l.href != null) return urljoin(baseUrl, l.href);
  }
  return null;
}

/// Python load_publication: a full publication's links are relative to
/// its own (self) URL, when it has one.
String selfBaseUrl(Publication pub, String baseUrl) {
  for (final l in pub.links ?? const <Link>[]) {
    if (l.hasRel('self') && (l.href?.isNotEmpty ?? false)) return urljoin(baseUrl, l.href);
  }
  return baseUrl;
}

/// Python _fetch_full_metadata: the fetched manifest, with what it lacks
/// taken from the feed's copy (cover images, description, file size, or
/// all the metadata).
Publication mergeManifest(Publication fromFeed, Publication full) {
  final out = full.toJson();
  final feed = fromFeed.toJson();
  bool empty(Object? v) => v == null || (v is List && v.isEmpty) || (v is String && v.isEmpty);

  if (empty(out['images']) && !empty(feed['images'])) out['images'] = feed['images'];
  final fullMeta = out['metadata'];
  final feedMeta = feed['metadata'];
  if (fullMeta is Map && feedMeta is Map) {
    for (final key in const ['description', 'numberOfBytes']) {
      if (empty(fullMeta[key]) && !empty(feedMeta[key])) fullMeta[key] = feedMeta[key];
    }
  } else if (fullMeta == null && feedMeta != null) {
    out['metadata'] = feedMeta;
  }
  return Publication.fromJson(out) ?? full;
}

/// Python _fetch_progression: the publication's progression URL, resolved
/// against [baseUrl], or null.
String? progressionUrl(Publication pub, String baseUrl) {
  for (final l in pub.links ?? const <Link>[]) {
    if (l.rels.any(kDetailProgressionRels.contains) && (l.href?.isNotEmpty ?? false)) return urljoin(baseUrl, l.href);
  }
  return null;
}
