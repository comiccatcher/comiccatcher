// Catalog icon candidates and scores, as Python's _discover_icon.

import 'dart:convert';

import 'package:comiccatcher_flutter/core/feed/icon_candidates.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, int> _scores(List<IconCandidate> c) => {for (final x in c) x.url: x.score};

void main() {
  const base = 'https://example.org/codex/opds/v1.2/';

  group('OPDS 1 feed', () {
    test('icon and logo elements, icon/logo links, the auth document', () {
      const xml = '''<?xml version="1.0"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <icon>
    /static/icon.png
  </icon>
  <logo>/static/favicon-big.png</logo>
  <link rel="http://opds-spec.org/image/thumbnail" href="/thumb.jpg"/>
  <link rel="icon" href="logo.svg"/>
  <link rel="http://opds-spec.org/auth/document" href="/auth.json"/>
  <entry><icon>/not-top-level.png</icon></entry>
</feed>''';
      final info = feedIconCandidates(xml, 'application/atom+xml;profile=opds-catalog', base);
      expect(_scores(info.candidates), {
        'https://example.org/static/icon.png': kScoreOpdsIcon,
        'https://example.org/static/favicon-big.png': kScoreOpdsFavicon,
        'https://example.org/codex/opds/v1.2/logo.svg': kScoreOpdsIcon,
      });
      expect(info.authDocUrl, 'https://example.org/auth.json');
    });

    test('bare base64 images become data URIs', () {
      const xml = '<feed xmlns="http://www.w3.org/2005/Atom"><icon>image/png;base64,AAAA</icon></feed>';
      final info = feedIconCandidates(xml, 'application/xml', base);
      expect(info.candidates.single.url, 'data:image/png;base64,AAAA');
    });

    test('a feed that does not parse offers nothing', () {
      final info = feedIconCandidates('<feed', 'application/xml', base);
      expect(info.candidates, isEmpty);
      expect(info.authDocUrl, isNull);
    });
  });

  group('OPDS 2 feed', () {
    test('icon/logo links anywhere under links, navigation, publications and groups', () {
      final body = jsonEncode({
        'links': [
          {'rel': 'self', 'href': '/opds'},
          {'rel': ['icon', 'other'], 'href': '/a.png'},
          {'rel': 'authenticate', 'href': '/auth'},
        ],
        'groups': [
          {
            'navigation': [
              {'rel': 'logo', 'href': 'nav/favicon.png'},
            ],
            'publications': [
              {
                'links': [
                  {'rel': 'iconic', 'href': '/no-match.png'},
                ],
              },
            ],
          },
        ],
      });
      final info = feedIconCandidates(body, 'application/opds+json', base);
      expect(_scores(info.candidates), {
        'https://example.org/a.png': kScoreOpdsIcon,
        'https://example.org/codex/opds/v1.2/nav/favicon.png': kScoreOpdsFavicon,
      }, reason: 'rels match exactly in JSON, as Python list membership');
      expect(info.authDocUrl, 'https://example.org/auth');
    });
  });

  test('auth document from a 401 Link header', () {
    expect(authDocUrlFromLinkHeader('</auth/doc>; rel="http://opds-spec.org/auth/document"', base),
        'https://example.org/auth/doc');
    expect(authDocUrlFromLinkHeader('</x>; rel="next"', base), isNull);
  });

  test('auth document links and properties', () {
    final c = authDocIconCandidates({
      'links': [
        {'rel': 'logo', 'href': 'logo.png'},
        {'rel': 'help', 'href': 'help.html'},
      ],
      'logo': 'https://cdn.example.org/l.png',
    }, 'https://example.org/auth/doc.json');
    expect(_scores(c), {
      'https://example.org/auth/logo.png': kScoreAuthDocLink,
      'https://cdn.example.org/l.png': kScoreAuthDocProperty,
    });
  });

  test('site pages: the path levels deepest first (at most three), then the root; the port is kept', () {
    expect(siteSearchRoots('http://comics.example.test:8080/codex/opds/v1.2/feed/r/0/1'), [
      'http://comics.example.test:8080/codex/opds/v1.2/',
      'http://comics.example.test:8080/codex/opds/',
      'http://comics.example.test:8080/codex/',
      'http://comics.example.test:8080/',
    ]);
    expect(siteSearchRoots('https://example.org'), ['https://example.org/']);
  });

  test('web page links and meta images, with Python scores', () {
    const html = '''
<html><head>
<link rel="manifest" href="/site.webmanifest">
<link rel="apple-touch-icon" sizes="180x180" href="/apple-touch-icon.png">
<link rel="icon" type="image/png" sizes="32x32" href="/favicon-32x32.png">
<link rel="icon" sizes="512x512" href="/static/logo-large.png">
<link rel="stylesheet" href="/s.css">
<LINK REL='shortcut icon' HREF='/favicon.ico'>
<meta property="og:image" content="/og-logo.png">
<meta name="twitter:image" content="https://cdn.example.org/card.jpg">
<meta name="description" content="x">
</head></html>''';
    expect(_scores(htmlIconCandidates(html, 'https://example.org/codex/')), {
      'https://example.org/site.webmanifest': kScoreManifest,
      'https://example.org/apple-touch-icon.png': kScoreAppleTouchIcon + 20,
      // 10 - 5 (32) - 10 (favicon) is not above 0: dropped, as in Python.
      'https://example.org/static/logo-large.png': kScoreLinkIcon + 40 + kScoreNameBonus,
      'https://example.org/og-logo.png': kScoreMetaImage + kScoreMetaLogoBonus,
      'https://cdn.example.org/card.jpg': kScoreMetaImage,
    });
    final manifest = htmlIconCandidates(html, 'https://example.org/').first;
    expect(manifest.isManifest, isTrue);
  });

  test('probes: well-known paths not already found', () {
    final found = [const IconCandidate('https://example.org/favicon.ico', 1, 'x')];
    expect(_scores(probeCandidates('https://example.org/codex/opds', found)), {
      'https://example.org/apple-touch-icon.png': kScoreProbeApple,
      'https://example.org/android-chrome-512x512.png': kScoreProbeChrome,
    });
  });

  test('ranking: highest score first, ties keep their order', () {
    final ranked = rankCandidates(const [
      IconCandidate('a', 15, ''),
      IconCandidate('b', 90, ''),
      IconCandidate('c', 15, ''),
      IconCandidate('d', 120, ''),
    ]);
    expect(ranked.map((c) => c.url), ['d', 'b', 'a', 'c']);
  });

  test('manifest icons: largest first (not Python\'s text order)', () {
    final urls = manifestIconUrls({
      'icons': [
        {'src': 'i96.png', 'sizes': '96x96'},
        {'src': 'i512.png', 'sizes': '512x512'},
        {'src': 'any.svg', 'sizes': 'any'},
        {'src': 'multi.ico', 'sizes': '16x16 256x256'},
        {'sizes': '1024x1024'},
      ],
    }, 'https://example.org/static/site.webmanifest');
    expect(urls, [
      'https://example.org/static/i512.png',
      'https://example.org/static/multi.ico',
      'https://example.org/static/i96.png',
      'https://example.org/static/any.svg',
    ]);
  });

  test('manifest icons: the plain ones before those only for masking (Komga\'s manifest)', () {
    final urls = manifestIconUrls({
      'icons': [
        {'src': 'favicon-32x32.png', 'sizes': '32x32'},
        {'src': 'android-chrome-512x512.png', 'sizes': '512x512'},
        {'purpose': 'maskable', 'sizes': '1024x1024', 'src': 'maskable_icon.png'},
        {'purpose': 'monochrome', 'sizes': '2048x2048', 'src': 'mono.png'},
        {'purpose': 'maskable any', 'sizes': '192x192', 'src': 'both.png'},
        {'purpose': ' ', 'sizes': '64x64', 'src': 'blank.png'},
      ],
    }, 'http://h/komga/manifest.json');
    expect(urls.map((u) => u.split('/').last),
        ['android-chrome-512x512.png', 'both.png', 'blank.png', 'favicon-32x32.png', 'mono.png', 'maskable_icon.png']);
  });

  test('what counts as an icon response', () {
    expect(looksLikeIcon('image/png', 'https://x/a'), isTrue);
    expect(looksLikeIcon('application/octet-stream', 'https://x/a'), isTrue);
    expect(looksLikeIcon('text/plain', 'https://x/favicon.ICO'), isTrue);
    expect(looksLikeIcon('text/html', 'https://x/'), isFalse);
    expect(looksLikeIcon('text/html; charset=utf-8', 'https://x/assets/favicon-512x512.png'), isFalse,
        reason: "a web app's home page, sent for a path it doesn't have");
  });
}
