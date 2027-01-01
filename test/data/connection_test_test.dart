// "Test Connection" (Python _run_connection_test) against fake sites.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/feed/connection_test.dart';
import 'package:comiccatcher_flutter/data/local/database.dart' show kFeedKindOpds2;
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_icon_site.dart';

Future<FakeIconSite> _site() async => FakeIconSite.start(
    jsonDecode(File('test/fixtures/icon_sites/opds2_login_manifest.json').readAsStringSync()) as Map<String, dynamic>);

void main() {
  test('connected: Python\'s message, and the icon', () async {
    final site = await _site();
    addTearDown(site.close);
    final dio = createOpdsDio(site.auth);
    addTearDown(dio.close);
    final url = '${site.origin}/codex/opds/v2.0/';

    final r = await testFeedConnection(dio, url);
    expect(r.success, isTrue);
    expect((r.url, r.status, r.error), (url, 200, null));
    expect(r.icon?.url, '${site.origin}/codex/static/icon-512.png');
    expect(r.kind, kFeedKindOpds2, reason: 'an OPDS 2 feed');
  });

  test('wrong password: the status, no icon search', () async {
    final site = await _site();
    addTearDown(site.close);
    final dio = createOpdsDio(const FeedAuth(authType: kAuthBasic, username: 'reader', password: 'wrong'));
    addTearDown(dio.close);

    final r = await testFeedConnection(dio, '${site.origin}/codex/opds/v2.0/');
    expect(r.success, isFalse);
    expect((r.status, r.error, r.cloudflare), (401, null, false));
    expect(r.icon, isNull);
    expect(site.hits.keys, ['/codex/opds/v2.0/'], reason: 'nothing else is requested');
  });

  test('no server: the error', () async {
    final dio = createOpdsDio(const FeedAuth());
    addTearDown(dio.close);
    final r = await testFeedConnection(dio, 'http://127.0.0.1:9/opds');
    expect(r.success, isFalse);
    expect(r.status, isNull);
    expect(r.error, isNotEmpty);
  });

  test("Cloudflare's browser check: the status and why", () async {
    final dio = Dio()..httpClientAdapter = _CloudflareChallenge();
    addTearDown(dio.close);
    final r = await testFeedConnection(dio, 'https://demo.example/api/opds/key');
    expect(r.success, isFalse);
    expect((r.status, r.cloudflare), (403, true));
  });
}

/// Answers every request as Cloudflare's "Just a moment..." page does.
class _CloudflareChallenge implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async =>
      ResponseBody.fromString('<html><title>Just a moment...</title></html>', 403, headers: {
        Headers.contentTypeHeader: ['text/html; charset=UTF-8'],
        'cf-mitigated': ['challenge'],
        'server': ['cloudflare'],
      });

  @override
  void close({bool force = false}) {}
}
