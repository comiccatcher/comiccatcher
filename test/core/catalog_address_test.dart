import 'package:comiccatcher_flutter/core/feed/catalog_address.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("a key in the path or query doesn't show; the server does", () {
    expect(catalogServerAddress('https://kavita.example.test/api/opds/0f8e-secret-key'), 'https://kavita.example.test/…');
    expect(catalogServerAddress('http://example.test/opds?apikey=secret'), 'http://example.test/…');
  });

  test('the port stays, telling apart servers on one host', () {
    expect(catalogServerAddress('http://192.168.1.5:9810/codex/opds/v2.0'), 'http://192.168.1.5:9810/…');
    expect(catalogServerAddress('http://192.168.1.5:25600/opds/v2/catalog'), 'http://192.168.1.5:25600/…');
  });

  test('a bare server shows as it is', () {
    expect(catalogServerAddress('https://example.test'), 'https://example.test');
    expect(catalogServerAddress('https://example.test/'), 'https://example.test');
  });

  test('a user name and password in it are dropped', () {
    expect(catalogServerAddress('https://me:secret@example.test/opds'), 'https://example.test/…');
  });

  test('IPv6 keeps its brackets', () {
    expect(catalogServerAddress('http://[::1]:8080/opds'), 'http://[::1]:8080/…');
  });

  test("an address that can't be read shows nothing of itself", () {
    expect(catalogServerAddress('not a url key=secret'), '…');
    expect(catalogServerAddress('http://[bad'), '…');
  });
}
