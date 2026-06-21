import 'dart:convert';
import 'package:dio/dio.dart';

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

      // Phase 1: OPDS Root Document Check (we skip auth doc specific parsing for now as it needs auth)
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
