// A local HTTP server answering as a fake catalog site describes
// (test/fixtures/icon_sites), the same way as Python's serve_icon_site in
// comiccatcher tests/golden/dump_golden.py.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/data/opds/opds_http.dart';

/// Serves [site] as Python's serve_icon_site does; counts requests by path.
class FakeIconSite {
  final Map<String, dynamic> site;
  final HttpServer server;
  final Map<String, int> hits = {};

  FakeIconSite._(this.site, this.server);

  static Future<FakeIconSite> start(Map<String, dynamic> site) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final s = FakeIconSite._(site, server);
    server.listen(s._answer);
    return s;
  }

  String get origin => 'http://127.0.0.1:${server.port}';

  String? get _expectedAuth {
    final c = site['credentials'];
    if (c == null) return null;
    return 'Basic ${base64.encode(utf8.encode('${c['username']}:${c['password']}'))}';
  }

  Future<void> _answer(HttpRequest req) async {
    final path = req.uri.path;
    hits[path] = (hits[path] ?? 0) + 1;
    final route = (site['routes'] as Map<String, dynamic>)[path] as Map<String, dynamic>?;
    final res = req.response;
    if (route == null) {
      res.statusCode = 404;
      res.write('not found');
    } else if (route['auth'] == true &&
        (_expectedAuth == null || req.headers.value(HttpHeaders.authorizationHeader) != _expectedAuth)) {
      res.statusCode = 401;
      if (route['deny_link'] != null) res.headers.set('Link', route['deny_link']);
      res.write('unauthorized');
    } else {
      res.statusCode = route['status'] as int;
      res.headers.set(HttpHeaders.contentTypeHeader, route['type'] as String);
      res.add(route.containsKey('body_b64')
          ? base64.decode(route['body_b64'] as String)
          : utf8.encode(route['body'] as String));
    }
    await res.close();
  }

  FeedAuth get auth {
    final c = site['credentials'];
    return c == null
        ? const FeedAuth()
        : FeedAuth(authType: kAuthBasic, username: c['username'] as String, password: c['password'] as String);
  }

  Future<void> close() => server.close(force: true);
}


