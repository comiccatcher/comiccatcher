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

/// What the test found.
class ConnectionTestResult {
  final bool success;

  /// Python's message text (shown under SUCCESS / CONNECTION FAILED).
  final String message;

  /// The catalog's icon, when connected and one was found.
  final DiscoveredIcon? icon;

  const ConnectionTestResult({required this.success, required this.message, this.icon});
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
    return ConnectionTestResult(success: false, message: 'Error: ${_describe(e)}');
  }
  final status = response.statusCode ?? 0;
  if (status >= kHttpErrorStatus) {
    final cloudflare = isCloudflareChallenge(response.headers) ? '\n\n$kCloudflareChallengeMessage' : '';
    return ConnectionTestResult(success: false, message: 'Server returned status $status$cloudflare');
  }
  final icon = await discoverFeedIcon(dio, url);
  var message = 'Connected successfully to $url.\nStatus Code: $status';
  if (_debug) message += '\n\nIcon found via: ${icon?.source ?? 'None'}';
  return ConnectionTestResult(success: true, message: message, icon: icon);
}
