import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:xml/xml.dart';

class IconCandidate {
  final String url;
  int score;
  final String source;
  final bool isManifest;

  IconCandidate({
    required this.url,
    required this.score,
    required this.source,
    this.isManifest = false,
  });
}

class IconDiscovery {
  static Future<String?> discoverFeedIcon(String url) async {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
    ));
    try {
      final uri = Uri.parse(url);
      List<IconCandidate> candidates = [];

      // Phase 1: OPDS Root Document Check
      String? authDocUrl;
      
      String resolveUrl(String base, String h) {
        if (h.isEmpty) return '';
        if (h.startsWith('data:') || h.startsWith('image/') || h.contains(';base64,')) {
          return h.startsWith('data:') ? h : 'data:$h';
        }
        try {
          return Uri.parse(base).resolve(h).toString();
        } catch (_) {
          return h;
        }
      }

      try {
        final resp = await dio.get(
          url,
          options: Options(receiveTimeout: const Duration(seconds: 5), validateStatus: (status) => true),
        );
        
        if (resp.statusCode == 200) {
          final ct = resp.headers.value('content-type')?.toLowerCase() ?? '';
          if (ct.contains('xml') || ct.contains('atom')) {
            try {
              final doc = XmlDocument.parse(resp.data.toString());
              for (final child in doc.rootElement.children) {
                if (child is XmlElement) {
                  final tag = child.name.local;
                  if (tag == 'icon' || tag == 'logo') {
                    final hVal = resolveUrl(url, child.innerText.trim());
                    int score = 15;
                    if (hVal.toLowerCase().contains('favicon')) score = 5;
                    if (hVal.isNotEmpty) candidates.add(IconCandidate(url: hVal, score: score, source: 'OPDS $tag'));
                  } else if (tag == 'link') {
                    final rel = child.getAttribute('rel') ?? '';
                    final href = child.getAttribute('href') ?? '';
                    if (href.isNotEmpty) {
                      if (rel.contains('authenticate') || rel.contains('http://opds-spec.org/auth/document')) {
                        authDocUrl = resolveUrl(url, href);
                      }
                      if (rel.contains('logo') || rel.contains('icon')) {
                        final hVal = resolveUrl(url, href);
                        int score = 15;
                        if (hVal.toLowerCase().contains('favicon')) score = 5;
                        candidates.add(IconCandidate(url: hVal, score: score, source: 'OPDS rel $rel'));
                      }
                    }
                  }
                }
              }
            } catch (_) {}
          } else {
            try {
              final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
              List<dynamic> toScan = [data];
              while (toScan.isNotEmpty) {
                final item = toScan.removeAt(0);
                if (item is! Map) continue;
                
                final relsRaw = item['rel'];
                final List<String> rels = relsRaw is List ? relsRaw.map((e) => e.toString()).toList() : (relsRaw is String ? [relsRaw] : []);
                final href = item['href']?.toString();
                
                if (href != null && href.isNotEmpty) {
                  if (rels.any((r) => r.contains('authenticate') || r.contains('http://opds-spec.org/auth/document'))) {
                    authDocUrl = resolveUrl(url, href);
                  }
                  if (rels.any((r) => r.contains('logo') || r.contains('icon'))) {
                    final hVal = resolveUrl(url, href);
                    int score = 15;
                    if (hVal.toLowerCase().contains('favicon')) score = 5;
                    candidates.add(IconCandidate(url: hVal, score: score, source: 'OPDS JSON $rels'));
                  }
                }
                
                for (final key in ['links', 'navigation', 'publications', 'groups']) {
                  final val = item[key];
                  if (val is List) {
                    toScan.addAll(val.whereType<Map>());
                  } else if (val is Map) {
                    toScan.add(val);
                  }
                }
              }
            } catch (_) {}
          }
        } else if (resp.statusCode == 401) {
          final linkHeader = resp.headers.value('Link') ?? '';
          if (linkHeader.contains('authenticate') || linkHeader.contains('http://opds-spec.org/auth/document')) {
            final match = RegExp(r'<(.*?)>;\s*rel="(?:authenticate|http://opds-spec.org/auth/document)"').firstMatch(linkHeader);
            if (match != null) {
              authDocUrl = resolveUrl(url, match.group(1)!);
            }
          }
        }
        
        if (authDocUrl != null && authDocUrl!.isNotEmpty) {
          try {
            final authResp = await dio.get(
              authDocUrl!,
              options: Options(receiveTimeout: const Duration(seconds: 5)),
            );
            if (authResp.statusCode == 200) {
              final authData = authResp.data is String ? jsonDecode(authResp.data) : authResp.data;
              if (authData is Map) {
                final authLinks = authData['links'] as List? ?? [];
                for (final al in authLinks) {
                  if (al is Map) {
                    final rel = al['rel']?.toString();
                    if (rel == 'logo' || rel == 'icon') {
                      final href = al['href']?.toString();
                      if (href != null) {
                        candidates.add(IconCandidate(url: resolveUrl(authDocUrl!, href), score: 25, source: 'Auth Doc Link'));
                      }
                    }
                  }
                }
                final c2 = authData['logo']?.toString() ?? authData['icon']?.toString();
                if (c2 != null && c2.isNotEmpty) {
                  final hVal = c2.startsWith('http') || c2.startsWith('data:') ? c2 : resolveUrl(authDocUrl!, c2);
                  candidates.add(IconCandidate(url: hVal, score: 20, source: 'Auth Doc Property'));
                }
              }
            }
          } catch (_) {}
        }
      } catch (_) {}

      // Phase 2: Site HTML Probing
      List<String> searchRoots = [];
      searchRoots.add('${uri.scheme}://${uri.host}:${uri.hasPort ? uri.port : ''}/');

      final pathSegments = uri.pathSegments.where((p) => p.isNotEmpty).toList();
      String currentPath = '';
      for (int i = 0; i < pathSegments.length && i < 3; i++) {
        currentPath += '/${pathSegments[i]}';
        searchRoots.add('${uri.scheme}://${uri.host}:${uri.hasPort ? uri.port : ''}$currentPath/');
      }

      searchRoots = searchRoots.toSet().toList().reversed.toList();

      for (final rootUrl in searchRoots) {
        try {
          final response = await dio.get(rootUrl);
          if (response.statusCode == 200) {
            final ct = response.headers.value('content-type')?.toLowerCase() ?? '';
            if (ct.contains('text/html') || ct.contains('text/plain')) {
              final html = response.data.toString();

              // Parse <link>
              final linkRegex = RegExp(r'<link([^>]+)>', caseSensitive: false);
              for (final match in linkRegex.allMatches(html)) {
                final attrs = match.group(1) ?? '';
                final relMatch = RegExp("rel=[\"'](.*?)[\"']", caseSensitive: false).firstMatch(attrs);
                final hrefMatch = RegExp("href=[\"'](.*?)[\"']", caseSensitive: false).firstMatch(attrs);
                final sizesMatch = RegExp("sizes=[\"'](.*?)[\"']", caseSensitive: false).firstMatch(attrs);

                if (relMatch != null && hrefMatch != null) {
                  final rel = relMatch.group(1)!.toLowerCase();
                  final href = hrefMatch.group(1)!;
                  final sizes = sizesMatch?.group(1)?.toLowerCase() ?? '';

                  final hVal = Uri.parse(rootUrl).resolve(href).toString();
                  int score = 0;
                  bool isManifest = false;

                  if (rel.contains('manifest')) {
                    score = 120;
                    isManifest = true;
                  } else if (rel.contains('apple-touch-icon')) {
                    score = 90;
                  } else if (rel.contains('icon')) {
                    score = 10;
                  }

                  if (sizes.contains('512')) score += 40;
                  else if (sizes.contains('256')) score += 30;
                  else if (sizes.contains('192')) score += 25;
                  else if (sizes.contains('180') || sizes.contains('152')) score += 20;
                  else if (sizes.contains('32')) score -= 5;
                  else if (sizes.contains('16')) score -= 8;

                  if (hVal.toLowerCase().contains(RegExp(r'(chrome|large|logo|branding)'))) score += 15;
                  if (hVal.toLowerCase().contains('favicon')) score -= 10;

                  if (score > 0) {
                    candidates.add(IconCandidate(url: hVal, score: score, source: 'Site $rel', isManifest: isManifest));
                  }
                }
              }

              // Parse <meta>
              final metaRegex = RegExp(r'<meta([^>]+)>', caseSensitive: false);
              for (final match in metaRegex.allMatches(html)) {
                final attrs = match.group(1) ?? '';
                final propMatch = RegExp("(?:property|name)=[\"'](.*?)[\"']", caseSensitive: false).firstMatch(attrs);
                final contentMatch = RegExp("content=[\"'](.*?)[\"']", caseSensitive: false).firstMatch(attrs);

                if (propMatch != null && contentMatch != null) {
                  final prop = propMatch.group(1)!.toLowerCase();
                  final content = contentMatch.group(1)!;

                  if (prop == 'og:image' || prop == 'twitter:image') {
                    int score = 50;
                    final cVal = Uri.parse(rootUrl).resolve(content).toString();
                    if (cVal.toLowerCase().contains('logo')) score += 10;
                    candidates.add(IconCandidate(url: cVal, score: score, source: 'Meta $prop'));
                  }
                }
              }
            }
          }
        } catch (e) {
          // Ignore
        }
      }

      // Phase 3: Probes
      final base = '${uri.scheme}://${uri.host}:${uri.hasPort ? uri.port : ''}';
      final probes = ['/apple-touch-icon.png', '/android-chrome-512x512.png', '/favicon.ico'];
      for (final path in probes) {
        final probeUrl = Uri.parse(base).resolve(path).toString();
        if (!candidates.any((c) => c.url == probeUrl)) {
          int score = 2;
          if (path.contains('apple')) score = 85;
          if (path.contains('chrome')) score = 80;
          candidates.add(IconCandidate(url: probeUrl, score: score, source: 'Domain Probe'));
        }
      }

      candidates.sort((a, b) => b.score.compareTo(a.score));

      for (final cand in candidates) {
        if (cand.isManifest) {
          try {
            final mResp = await dio.get(
              cand.url,
              options: Options(receiveTimeout: const Duration(seconds: 3)),
            );
            if (mResp.statusCode == 200) {
              final Map<String, dynamic> mData = mResp.data is String ? jsonDecode(mResp.data) : mResp.data;
              final List<dynamic> icons = mData['icons'] ?? [];
              icons.sort((a, b) {
                final s1 = a['sizes']?.toString() ?? '0x0';
                final s2 = b['sizes']?.toString() ?? '0x0';
                return s2.compareTo(s1);
              });

              for (final mi in icons) {
                final src = mi['src']?.toString();
                if (src != null) {
                  final mHref = Uri.parse(cand.url).resolve(src).toString();
                  if (await _isValidIcon(mHref, dio)) {
                    return mHref;
                  }
                }
              }
            }
          } catch (e) {
            // Ignore
          }
        } else {
          if (await _isValidIcon(cand.url, dio)) {
            return cand.url;
          }
        }
      }
    } catch (e) {
      print('Icon discovery failed: $e');
    } finally {
      dio.close();
    }
    return null;
  }

  static Future<bool> _isValidIcon(String url, Dio dio) async {
    try {
      final res = await dio.head(
        url,
        options: Options(receiveTimeout: const Duration(seconds: 3)),
      );
      if (res.statusCode == 200) {
        final ct = res.headers.value('content-type') ?? '';
        return ct.startsWith('image/');
      }
    } catch (e) {
      // Sometimes HEAD fails, try GET with Range
      try {
        final res = await dio.get(
          url,
          options: Options(
            receiveTimeout: const Duration(seconds: 3),
            headers: {'Range': 'bytes=0-1024'},
          ),
        );
        if (res.statusCode == 200 || res.statusCode == 206) {
          final ct = res.headers.value('content-type') ?? '';
          return ct.startsWith('image/');
        }
      } catch (_) {}
    }
    return false;
  }
}
