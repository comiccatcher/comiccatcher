// "Test Connection" in the catalog dialog: can the catalog be reached with
// the settings as entered, and what is its icon?
//
// port: ui/views/feed_management.py (FeedEditDialog._run_connection_test)

import 'dart:io';

import 'package:dio/dio.dart';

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

  const ConnectionTestResult({required this.url, this.status, this.error, this.cloudflare = false, this.icon, this.debugNote});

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
      url: url, status: status, icon: icon, debugNote: _debug ? 'Icon found via: ${icon?.source ?? 'None'}' : null);
}
