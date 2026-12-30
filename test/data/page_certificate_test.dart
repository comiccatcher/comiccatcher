// HTTPS for the TV's pages: the install's own certificate, made once and
// kept; a page server answers over it.
import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:comiccatcher_flutter/data/setup/page_certificate.dart';
import 'package:comiccatcher_flutter/data/setup/upload_server.dart';
import 'package:comiccatcher_flutter/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

late Directory dir;

String _unwrapped(String pem) => pem.replaceAll(RegExp(r'\s'), '');

/// GETs [url], accepting [certificate] alone (as a browser told to go
/// on).
Future<(int, String)> _get(String url, PageCertificate certificate) async {
  final client = HttpClient()
    // (The same certificate, its PEM lines wrapped differently.)
    ..badCertificateCallback = (cert, host, port) => _unwrapped(cert.pem) == _unwrapped(certificate.certificate);
  final res = await (await client.getUrl(Uri.parse(url))).close();
  final body = await res.transform(utf8.decoder).join();
  client.close();
  return (res.statusCode, body);
}

void main() {
  setUp(() => dir = Directory.systemTemp.createTempSync('cc_cert'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('made the first time, kept, then the same one', () async {
    final first = await pageCertificate(dir.path);
    expect(first.certificate, startsWith('-----BEGIN CERTIFICATE-----'));
    expect(File(p.join(dir.path, kPageCertificateFile)).readAsStringSync(), first.certificate);
    expect(File(p.join(dir.path, kPageKeyFile)).readAsStringSync(), first.key);
    // (A new one would have a new key.)
    final again = await pageCertificate(dir.path);
    expect(again.certificate, first.certificate);
    expect(again.key, first.key);
  });

  test("each install's its own", () {
    expect(makePageCertificate().key, isNot(makePageCertificate().key));
  });

  test('a page served over HTTPS; restarted over HTTP, the same code', () async {
    final certificate = await pageCertificate(dir.path);
    final server = UploadServer(store: () => libraryStoreFor(dir.path), staging: Directory(p.join(dir.path, 'staging')))
      ..l10n = AppLocalizationsEn();
    addTearDown(server.stop);
    await server.start(bind: InternetAddress.loopbackIPv4, port: 0, secure: certificate.context());
    expect(server.secure, isTrue);
    final secure = server.address('127.0.0.1');
    expect(secure, startsWith('https://'));
    final (status, page) = await _get(secure, certificate);
    expect(status, HttpStatus.ok);
    expect(page, contains('<form id="send"'));

    final port = server.port;
    await server.restart();
    expect(server.secure, isFalse);
    expect(server.port, port, reason: 'the same port, still free');
    final plain = server.address('127.0.0.1');
    expect(plain, 'http://127.0.0.1:$port/${server.code}/');
    final res = await (await HttpClient().getUrl(Uri.parse(plain))).close();
    expect(res.statusCode, HttpStatus.ok);
    await res.drain<void>();
  });
}
