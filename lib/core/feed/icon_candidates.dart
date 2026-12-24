// Catalog icon candidates and their scores: where a server's icon may be
// found, and how likely each place is to hold a good one. Fetching and
// checking the candidates is in data/feed/feed_icon_discovery.dart.
//
// port: ui/views/feed_management.py (FeedEditDialog._discover_icon)
//
// Sources, as in Python:
// - the catalog's own feed: OPDS 1 <icon>/<logo> and icon/logo links,
//   OPDS 2 links with rel icon or logo (searched through links,
//   navigation, publications and groups), and the authentication
//   document's link (also from a 401's Link header);
// - the authentication document: icon/logo links and properties;
// - the server's web pages (the site root and up to three levels of the
//   catalog path): <link> icons, web app manifests, og:image and
//   twitter:image;
// - well-known paths on the server.
//
// Deliberate differences in a web app manifest's icons: Python sorts them
// by their "sizes" text, so "96x96" comes before "512x512"; here the
// largest comes first, which is what that sort means to do. And icons only
// for masking (purpose "maskable" or "monochrome": a logo padded inside a
// background, made to be cut to a launcher's shape) come after the plain
// ones, which suit a small square icon.

import 'dart:convert';

import 'package:xml/xml.dart';

import '../util/url.dart';

/// A place an icon may be, with its score (higher is tried first).
class IconCandidate {
  final String url;
  final int score;

  /// Where it was found (for debugging, as Python's "Icon found via").
  final String source;

  /// A web app manifest: its icons are the real candidates.
  final bool isManifest;

  const IconCandidate(this.url, this.score, this.source, {this.isManifest = false});

  @override
  String toString() => 'IconCandidate($score, $source, $url)';
}

// Python's scores.
const int kScoreOpdsIcon = 15;
const int kScoreOpdsFavicon = 5;
const int kScoreAuthDocLink = 25;
const int kScoreAuthDocProperty = 20;
const int kScoreManifest = 120;
const int kScoreAppleTouchIcon = 90;
const int kScoreLinkIcon = 10;
const int kScoreMetaImage = 50;
const int kScoreMetaLogoBonus = 10;
const int kScoreNameBonus = 15;
const int kScoreFaviconPenalty = 10;
const int kScoreProbeApple = 85;
const int kScoreProbeChrome = 80;
const int kScoreProbeDefault = 2;

/// Python: score adjustments by the "sizes" attribute, first match wins.
const List<(String, int)> kSizeScores = [
  ('512', 40),
  ('256', 30),
  ('192', 25),
  ('180', 20),
  ('152', 20),
  ('32', -5),
  ('16', -8),
];

/// URL words that suggest a large or branded image.
const List<String> kBrandingWords = ['chrome', 'large', 'logo', 'branding'];

/// Python: the site's root and at most this many levels of the path.
const int kMaxSearchDepth = 3;

/// Well-known icon paths probed on the server, in Python's order.
const List<String> kProbePaths = ['/apple-touch-icon.png', '/android-chrome-512x512.png', '/favicon.ico'];

const String _relAuthenticate = 'authenticate';
const String _relAuthDocument = 'http://opds-spec.org/auth/document';
const String _favicon = 'favicon';

/// What a catalog's feed offers: icon candidates and the authentication
/// document, if it links one.
typedef FeedIconInfo = ({List<IconCandidate> candidates, String? authDocUrl});

/// Python _resolve (OPDS 1): data URIs (also bare "image/…;base64,…") are
/// kept; anything else resolves against [base].
String? _resolveOpds1(String base, String? h) {
  if (h == null || h.isEmpty) return null;
  if (h.startsWith('data:') || h.startsWith('image/') || h.contains(';base64,')) {
    return h.startsWith('data:') ? h : 'data:$h';
  }
  return urljoin(base, h);
}

int _opdsScore(String url) => url.toLowerCase().contains(_favicon) ? kScoreOpdsFavicon : kScoreOpdsIcon;

/// Candidates in a catalog's feed at [url]: XML (OPDS 1) when
/// [contentType] says xml or atom, else JSON (OPDS 2). Unparseable bodies
/// give nothing.
FeedIconInfo feedIconCandidates(String body, String contentType, String url) {
  final ct = contentType.toLowerCase();
  final out = <IconCandidate>[];
  String? authDoc;
  if (ct.contains('xml') || ct.contains('atom')) {
    try {
      final root = XmlDocument.parse(body).rootElement;
      for (final child in root.childElements) {
        final tag = child.name.local;
        if (tag == 'icon' || tag == 'logo') {
          final h = _resolveOpds1(url, child.innerText.trim());
          if (h != null) out.add(IconCandidate(h, _opdsScore(h), 'OPDS $tag'));
        }
        if (tag == 'link') {
          final rel = child.getAttribute('rel') ?? '';
          final href = child.getAttribute('href');
          if (href == null || href.isEmpty) continue;
          if (rel.contains(_relAuthenticate) || rel.contains(_relAuthDocument)) authDoc = _resolveOpds1(url, href);
          if (rel.contains('logo') || rel.contains('icon')) {
            final h = _resolveOpds1(url, href)!;
            out.add(IconCandidate(h, _opdsScore(h), 'OPDS $rel'));
          }
        }
      }
    } catch (_) {
      // Python: a feed that does not parse offers nothing.
    }
  } else {
    try {
      final toScan = <Object?>[jsonDecode(body)];
      while (toScan.isNotEmpty) {
        final item = toScan.removeAt(0);
        if (item is! Map) continue;
        final r = item['rel'];
        final rels = r is String ? [r] : (r is List ? r.map((e) => '$e').toList() : const <String>[]);
        final href = item['href'];
        if (href is String && href.isNotEmpty) {
          if (rels.contains(_relAuthenticate) || rels.contains(_relAuthDocument)) authDoc = urljoin(url, href);
          if (rels.contains('logo') || rels.contains('icon')) {
            final h = urljoin(url, href);
            out.add(IconCandidate(h, _opdsScore(h), 'OPDS $rels'));
          }
        }
        for (final key in const ['links', 'navigation', 'publications', 'groups']) {
          final v = item[key];
          if (v is List) {
            toScan.addAll(v.whereType<Map>());
          } else if (v is Map) {
            toScan.add(v);
          }
        }
      }
    } catch (_) {
      // As above.
    }
  }
  return (candidates: out, authDocUrl: authDoc);
}

/// The authentication document named in a 401 response's Link header.
String? authDocUrlFromLinkHeader(String linkHeader, String url) {
  if (!linkHeader.contains('rel="$_relAuthenticate"') && !linkHeader.contains('rel="$_relAuthDocument"')) return null;
  final m = RegExp(r'<(.*?)>;\s*rel="(?:authenticate|http://opds-spec.org/auth/document)"').firstMatch(linkHeader);
  return m == null ? null : urljoin(url, m.group(1));
}

/// Candidates in an authentication document [doc] (decoded JSON) fetched
/// from [authDocUrl].
List<IconCandidate> authDocIconCandidates(Object? doc, String authDocUrl) {
  if (doc is! Map) return const [];
  final out = <IconCandidate>[];
  final links = doc['links'];
  if (links is List) {
    for (final l in links.whereType<Map>()) {
      final rel = l['rel'];
      final href = l['href'];
      if ((rel == 'logo' || rel == 'icon') && href is String) {
        out.add(IconCandidate(urljoin(authDocUrl, href), kScoreAuthDocLink, 'Auth Doc Logo'));
      }
    }
  }
  final prop = doc['logo'] ?? doc['icon'];
  if (prop is String && prop.isNotEmpty) {
    final h = prop.startsWith('http') ? prop : urljoin(authDocUrl, prop);
    out.add(IconCandidate(h, kScoreAuthDocProperty, 'Auth Doc Property'));
  }
  return out;
}

/// Web pages that may name the server's icon: the catalog path's first
/// levels, deepest first, then the site root (Python search_roots).
List<String> siteSearchRoots(String url) {
  final u = Uri.parse(url);
  final origin = '${u.scheme}://${u.authority}';
  final parts = u.pathSegments.where((p) => p.isNotEmpty).toList();
  final roots = <String>['$origin/'];
  var path = '';
  for (var i = 0; i < parts.length && i < kMaxSearchDepth; i++) {
    path += '/${parts[i]}';
    roots.add('$origin$path/');
  }
  return roots.toSet().toList().reversed.toList();
}

final RegExp _linkTag = RegExp(r'<link([^>]+)>', caseSensitive: false);
final RegExp _metaTag = RegExp(r'<meta([^>]+)>', caseSensitive: false);
RegExp _attr(String name) => RegExp('$name=["\'](.*?)["\']', caseSensitive: false);
final RegExp _relAttr = _attr('rel');
final RegExp _hrefAttr = _attr('href');
final RegExp _sizesAttr = _attr('sizes');
final RegExp _propAttr = _attr('(?:property|name)');
final RegExp _contentAttr = _attr('content');

/// Candidates in a web page [html] served at [rootUrl].
List<IconCandidate> htmlIconCandidates(String html, String rootUrl) {
  final out = <IconCandidate>[];
  for (final m in _linkTag.allMatches(html)) {
    final attrs = m.group(1)!;
    final rel = _relAttr.firstMatch(attrs)?.group(1)?.toLowerCase();
    final href = _hrefAttr.firstMatch(attrs)?.group(1);
    if (rel == null || href == null) continue;
    final h = urljoin(rootUrl, href);
    final sizes = _sizesAttr.firstMatch(attrs)?.group(1)?.toLowerCase() ?? '';

    var score = 0;
    var manifest = false;
    if (rel.contains('manifest')) {
      score = kScoreManifest;
      manifest = true;
    } else if (rel.contains('apple-touch-icon')) {
      score = kScoreAppleTouchIcon;
    } else if (rel.contains('icon')) {
      score = kScoreLinkIcon;
    }
    for (final (size, adjust) in kSizeScores) {
      if (sizes.contains(size)) {
        score += adjust;
        break;
      }
    }
    final lower = h.toLowerCase();
    if (kBrandingWords.any(lower.contains)) score += kScoreNameBonus;
    if (lower.contains(_favicon)) score -= kScoreFaviconPenalty;
    if (score > 0) out.add(IconCandidate(h, score, 'Site $rel', isManifest: manifest));
  }
  for (final m in _metaTag.allMatches(html)) {
    final attrs = m.group(1)!;
    final prop = _propAttr.firstMatch(attrs)?.group(1)?.toLowerCase();
    final content = _contentAttr.firstMatch(attrs)?.group(1);
    if (prop == null || content == null) continue;
    if (prop == 'og:image' || prop == 'twitter:image') {
      final c = urljoin(rootUrl, content);
      final score = kScoreMetaImage + (c.toLowerCase().contains('logo') ? kScoreMetaLogoBonus : 0);
      out.add(IconCandidate(c, score, 'Meta $prop'));
    }
  }
  return out;
}

/// Well-known icon paths on [url]'s server not already among [found].
List<IconCandidate> probeCandidates(String url, List<IconCandidate> found) {
  final u = Uri.parse(url);
  final origin = '${u.scheme}://${u.authority}';
  final out = <IconCandidate>[];
  for (final path in kProbePaths) {
    final probe = urljoin(origin, path);
    if (found.any((c) => c.url == probe)) continue;
    final score = path.contains('apple')
        ? kScoreProbeApple
        : path.contains('chrome')
            ? kScoreProbeChrome
            : kScoreProbeDefault;
    out.add(IconCandidate(probe, score, 'Domain Probe'));
  }
  return out;
}

/// Highest score first; equal scores keep their order (Python's stable
/// sort).
List<IconCandidate> rankCandidates(List<IconCandidate> all) {
  final indexed = all.indexed.toList()
    ..sort((a, b) {
      final byScore = b.$2.score.compareTo(a.$2.score);
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
  return [for (final (_, c) in indexed) c];
}

/// The largest side named in a manifest icon's "sizes" ("192x192 512x512",
/// "any"); 0 when none.
int _largestSize(Object? sizes) {
  if (sizes is! String) return 0;
  var best = 0;
  for (final m in RegExp(r'(\d+)x(\d+)').allMatches(sizes)) {
    final side = int.parse(m.group(1)!);
    if (side > best) best = side;
  }
  return best;
}

/// What marks a web page's content type.
const String kHtmlTypeMarker = 'html';

/// The purpose of a manifest icon drawn as it is (the default).
const String kManifestPurposeAny = 'any';

/// Whether a manifest icon may be drawn as it is: its "purpose" (space
/// separated) is missing or includes "any".
bool _plainIcon(Object? purpose) =>
    purpose is! String || purpose.trim().isEmpty || purpose.toLowerCase().split(RegExp(r'\s+')).contains(kManifestPurposeAny);

/// Icon URLs in a web app manifest [doc] (decoded JSON) fetched from
/// [manifestUrl]: the plain ones, then those only for masking, each
/// largest first.
List<String> manifestIconUrls(Object? doc, String manifestUrl) {
  if (doc is! Map) return const [];
  final icons = doc['icons'];
  if (icons is! List) return const [];
  final withSrc = icons.whereType<Map>().where((i) => i['src'] is String).toList();
  final indexed = withSrc.indexed.toList()
    ..sort((a, b) {
      final plainA = _plainIcon(a.$2['purpose']), plainB = _plainIcon(b.$2['purpose']);
      if (plainA != plainB) return plainA ? -1 : 1;
      final bySize = _largestSize(b.$2['sizes']).compareTo(_largestSize(a.$2['sizes']));
      return bySize != 0 ? bySize : a.$1.compareTo(b.$1);
    });
  return [for (final (_, i) in indexed) urljoin(manifestUrl, i['src'] as String)];
}

/// Python is_valid_icon's test of a fetched candidate: an image type, a
/// generic binary type (some servers), or an image file name. Not in
/// Python: a web page never counts, whatever its name (a web app such as
/// Stump answers every unknown path with its home page).
bool looksLikeIcon(String contentType, String url) {
  final ct = contentType.toLowerCase();
  if (ct.contains(kHtmlTypeMarker)) return false;
  return ct.contains('image') ||
      ct.contains('octet-stream') ||
      const ['.ico', '.png', '.jpg', '.jpeg', '.webp'].any(url.toLowerCase().endsWith);
}
