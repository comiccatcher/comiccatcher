import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:xml/xml.dart';
import '../local/database.dart';
import '../models/opds.dart';
import 'opds_parser.dart';
import '../../utils/logger.dart';

final _logger = getLogger('net');

// Named constants to avoid hard-coded literals
const String kReasonSuperceded = 'Superceded by new request';
const String kReasonAborted = 'Aborted all requests';
const String kHeaderAccept = 'Accept';
const String kHeaderAuthorization = 'Authorization';
const String kHeaderXApiKey = 'X-API-Key';
const String kAuthBasic = 'basic';
const String kAuthBearer = 'bearer';
const String kAuthApiKey = 'apikey';

const String kAcceptHeaderValue = 'application/opds+json, application/atom+xml;q=0.9, */*;q=0.1';
const String kOsddAcceptHeaderValue = 'application/xml, text/xml, */*';

// Helper function to resolve relative URLs
String _urlJoin(String base, String relative) {
  try {
    var resolved = Uri.parse(base).resolve(relative).toString();
    resolved = resolved.replaceAll('%7B', '{').replaceAll('%7D', '}');
    return resolved;
  } catch (_) {
    return relative;
  }
}

class OPDSClient {
  final Dio _dio;
  final Map<String, OPDSFeed> _cache = {};
  final Map<String, Publication> _pubCache = {};
  final Map<String, CancelToken> _pendingTokens = {};

  OPDSClient({Dio? dio}) : _dio = dio ?? Dio() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          _logger.info('-> ${options.method} ${options.uri}');
          return handler.next(options);
        },
        onResponse: (response, handler) {
          _logger.info('<- ${response.statusCode} ${response.requestOptions.uri}');
          return handler.next(response);
        },
        onError: (DioException e, handler) {
          _logger.severe('<- ${e.response?.statusCode} Error ${e.requestOptions.uri}: ${e.message}');
          return handler.next(e);
        },
      ),
    );
  }

  Dio get dio => _dio;

  /// Fetches an OPDS feed from the given [url].
  /// Configures headers and basic/bearer/api-key auth using the [feed] DB record.
  Future<OPDSFeed> getFeed(String url, {Feed? feed, bool forceRefresh = false}) async {
    if (!forceRefresh && _cache.containsKey(url)) {
      return _cache[url]!;
    }

    // Cancel existing task for this URL if any
    if (_pendingTokens.containsKey(url)) {
      _pendingTokens[url]!.cancel(kReasonSuperceded);
      _pendingTokens.remove(url);
    }

    final cancelToken = CancelToken();
    _pendingTokens[url] = cancelToken;

    try {
      final verifySsl = feed?.verifySsl ?? true;
      _setupSslVerification(_dio, verifySsl);

      final headers = _buildHeaders(feed);
      final response = await _dio.get<dynamic>(
        url,
        cancelToken: cancelToken,
        options: Options(
          headers: headers,
          responseType: ResponseType.plain,
        ),
      );

      final contentType = response.headers.value('content-type')?.toLowerCase() ?? '';
      final isXml = contentType.contains('xml') || contentType.contains('atom');

      OPDSFeed parsedFeed;
      if (isXml) {
        final xmlText = response.data.toString();
        parsedFeed = OPDSParser.parseOPDS12(xmlText, url);
      } else {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          parsedFeed = OPDSParser.parseOPDS2(data, url);
        } else if (data is String) {
          try {
            final jsonMap = json.decode(data) as Map<String, dynamic>;
            parsedFeed = OPDSParser.parseOPDS2(jsonMap, url);
          } catch (_) {
            parsedFeed = OPDSParser.parseOPDS12(data, url);
          }
        } else {
          throw FormatException('Unsupported response data type: ${data.runtimeType}');
        }
      }

      // Eagerly resolve OSDD templates
      await _resolveSearchTemplates(parsedFeed, url, cancelToken);

      _cache[url] = parsedFeed;
      return parsedFeed;
    } finally {
      _pendingTokens.remove(url);
    }
  }

  /// Aborts all active network requests.
  void cancelAll() {
    for (final token in _pendingTokens.values) {
      token.cancel(kReasonAborted);
    }
    _pendingTokens.clear();
  }

  void clearCache({String? url}) {
    if (url != null) {
      _cache.remove(url);
      _pubCache.remove(url);
    } else {
      _cache.clear();
      _pubCache.clear();
    }
  }

  void _setupSslVerification(Dio dio, bool verifySsl) {
    final adapter = dio.httpClientAdapter;
    if (adapter is IOHttpClientAdapter) {
      adapter.createHttpClient = () {
        final client = HttpClient();
        if (!verifySsl) {
          client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
        }
        return client;
      };
    }
  }

  Map<String, String> _buildHeaders(Feed? feed) {
    final headers = <String, String>{
      kHeaderAccept: kAcceptHeaderValue,
    };
    
    try {
      final lang = Platform.localeName.replaceAll('_', '-');
      if (lang.isNotEmpty) {
        headers['Accept-Language'] = '$lang, *;q=0.5';
      }
    } catch (_) {}

    try {
      final os = Platform.operatingSystem;
      headers['User-Agent'] = 'comiccatcher_flutter ($os; Desktop)';
    } catch (_) {}
    if (feed == null) return headers;

    if (feed.authType == kAuthBasic && feed.username != null && feed.password != null) {
      final creds = '${feed.username}:${feed.password}';
      final base64Creds = base64.encode(utf8.encode(creds));
      headers[kHeaderAuthorization] = 'Basic $base64Creds';
    } else if (feed.authType == kAuthBearer && feed.bearerToken != null) {
      headers[kHeaderAuthorization] = 'Bearer ${feed.bearerToken}';
    } else if (feed.authType == kAuthApiKey && feed.apiKey != null) {
      headers[kHeaderXApiKey] = feed.apiKey!;
    }
    return headers;
  }

  Future<void> _resolveSearchTemplates(OPDSFeed feed, String sourceUrl, CancelToken cancelToken) async {
    final searchOsddLinks = <Link>[];
    for (final link in feed.links) {
      if (link.hasRel(kRelSearch) && link.type == kTypeOpenSearch && link.href != null) {
        searchOsddLinks.add(link);
      }
    }

    for (final link in searchOsddLinks) {
      try {
        final absHref = _urlJoin(sourceUrl, link.href!);
        final response = await _dio.get<String>(
          absHref,
          cancelToken: cancelToken,
          options: Options(
            headers: {kHeaderAccept: kOsddAcceptHeaderValue},
            responseType: ResponseType.plain,
          ),
        );

        if (response.statusCode == 200 && response.data != null) {
          final fixedText = response.data!
              .replaceAll('&', '&amp;')
              .replaceAll('&amp;amp;', '&amp;');
          
          final document = XmlDocument.parse(fixedText);
          final root = document.rootElement;
          for (final child in root.childElements) {
            if (child.name.local == 'Url') {
              final template = child.getAttribute('template');
              if (template != null) {
                final resolvedTemplate = _urlJoin(absHref, template);
                final typeVal = child.getAttribute('type') ?? kTypeAtomXml;
                feed.links.add(Link(
                  rel: kRelSearch,
                  href: resolvedTemplate,
                  type: typeVal,
                  templated: true,
                ));
              }
            }
          }
        }
      } catch (_) {
        // Fail silently and keep unresolved search link
      }
    }
  }

  /// Fetches a full OPDS/WebPub Publication from the given [url].
  Future<Publication> getPublication(String url, {Feed? feed, bool forceRefresh = false}) async {
    if (!forceRefresh && _pubCache.containsKey(url)) {
      return _pubCache[url]!;
    }

    final verifySsl = feed?.verifySsl ?? true;
    _setupSslVerification(_dio, verifySsl);

    final headers = _buildHeaders(feed);
    final response = await _dio.get<dynamic>(
      url,
      options: Options(
        headers: headers,
        responseType: ResponseType.json,
      ),
    );
    
    final data = response.data;
    
    Publication parsedPub;
    if (data is Map<String, dynamic>) {
       parsedPub = Publication.fromJson(data);
    } else if (data is String) {
       parsedPub = Publication.fromJson(json.decode(data) as Map<String, dynamic>);
    } else {
       throw FormatException('Unsupported response data type: ${data.runtimeType}');
    }

    if (parsedPub.metadata?.title == null || parsedPub.metadata!.title!.isEmpty) {
      _logger.warning('WARNING: getPublication fetched a publication with missing/empty title!');
      _logger.warning('URL: $url');
      _logger.warning('Raw Data snippet: ${data.toString().length > 300 ? data.toString().substring(0, 300) : data.toString()}');
    } else {
      _pubCache[url] = parsedPub;
    }

    return parsedPub;
  }
}
