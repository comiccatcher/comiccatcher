// "Test Connection" in the catalog dialog: can the catalog be reached with
// the settings as entered, and what is its icon?
//
// port: ui/views/feed_management.py (FeedEditDialog._run_connection_test)

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../local/database.dart' show kFeedKindOpds12, kFeedKindOpds2;
import '../opds/opds_http.dart';
import 'feed_icon_discovery.dart';

/// Python: any status below 400 counts as connected.
const int kHttpErrorStatus = 400;

/// What the test found (the dialog words it).
class ConnectionTestResult {
  /// The address tried.
  final String url;

  /// The server's HTTP status, when it answered.
  final int? status;

  /// Why there was no answer (the system's own text), when there wasn't.
  final String? error;

  /// The answer was Cloudflare's browser check.
  final bool cloudflare;

  /// The catalog's icon, when connected and one was found.
  final DiscoveredIcon? icon;

  /// With DEBUG=1 (Python's): where the icon was found, for developers.
  final String? debugNote;

  /// The kind of feed it answered with ([feedKindOf]), when connected.
  final String? kind;

  const ConnectionTestResult(
      {required this.url, this.status, this.error, this.cloudflare = false, this.icon, this.debugNote, this.kind});

  /// Python: any status below 400 counts as connected.
  bool get success => error == null && status != null && status! < kHttpErrorStatus;
}

/// Python's DEBUG=1: the message also says where the icon was found.
bool get _debug => Platform.environment['DEBUG'] == '1';

/// Python str(e) for a request that did not get a response.
String _describe(DioException e) {
  final inner = e.error;
  if (inner != null) return inner.toString();
  return e.message ?? e.type.name;
}

/// Requests [url] with [dio] (a client built from the dialog's settings);
/// when it answers, looks for its icon too.
Future<ConnectionTestResult> testFeedConnection(Dio dio, String url) async {
  final Response<String> response;
  try {
    response = await dio.get<String>(url, options: Options(validateStatus: (_) => true));
  } on DioException catch (e) {
    return ConnectionTestResult(url: url, error: _describe(e));
  }
  final status = response.statusCode ?? 0;
  if (status >= kHttpErrorStatus) {
    return ConnectionTestResult(url: url, status: status, cloudflare: isCloudflareChallenge(response.headers));
  }
  final icon = await discoverFeedIcon(dio, url);
  return ConnectionTestResult(
      url: url,
      status: status,
      icon: icon,
      kind: feedKindOf(response.data),
      debugNote: _debug ? 'Icon found via: ${icon?.source ?? 'None'}' : null);
}

/// The kind of feed [body] is: a JSON object is OPDS 2, an Atom feed
/// OPDS 1.2 (as the feed loader reads them); null for neither.
String? feedKindOf(String? body) {
  if (body == null) return null;
  try {
    return jsonDecode(body) is Map ? kFeedKindOpds2 : null;
  } on FormatException {
    return _atomFeed.hasMatch(body) ? kFeedKindOpds12 : null;
  }
}

/// An Atom feed's root element, with or without a namespace prefix.
final RegExp _atomFeed = RegExp(r'<(?:\w+:)?feed[\s>]');
