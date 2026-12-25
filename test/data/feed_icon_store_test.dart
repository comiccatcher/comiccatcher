// The catalog icon store: kept on disk apart from the cover cache, read
// without the network, fetched only when missing.

import 'dart:io';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

final Uint8List _bytes = Uint8List.fromList([1, 2, 3]);

void main() {
  late Directory tmp;
  late HttpServer server;
  late int hits;
  late String url;
  final dio = Dio();

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('icons');
    hits = 0;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) {
      hits++;
      r.response
        ..headers.contentType = ContentType('image', 'png')
        ..add(_bytes)
        ..close();
    });
    url = 'http://127.0.0.1:${server.port}/icon.png';
  });
  tearDown(() async {
    await server.close(force: true);
    await tmp.delete(recursive: true);
  });

  test('stored icons outlast the app (a new store reads them from disk)', () async {
    await FeedIconStore(dir: tmp).store(url, _bytes);
    expect(await FeedIconStore(dir: tmp).read(url), _bytes);
    expect(hits, 0);
  });

  test('reading a missing icon never goes to the network', () async {
    expect(await FeedIconStore(dir: tmp).read(url), isNull);
    expect(hits, 0);
  });

  test('fetchIfMissing: fetches once, then not again', () async {
    final store = FeedIconStore(dir: tmp);
    var told = 0;
    store.addListener(() => told++);
    await store.fetchIfMissing(url, dio);
    await store.fetchIfMissing(url, dio);
    expect(hits, 1);
    expect(told, 1);
    expect(await FeedIconStore(dir: tmp).read(url), _bytes);
  });

  test('a server that is down: nothing stored, no throw', () async {
    await server.close(force: true);
    final store = FeedIconStore(dir: tmp);
    await store.fetchIfMissing(url, dio);
    expect(await store.read(url), isNull);
  });

  test('an icon from earlier versions (cover cache folder) is copied over, not fetched', () async {
    final covers = Directory('${tmp.path}/covers');
    final icons = Directory('${tmp.path}/icons');
    await CoverCache(dio, diskDir: covers).store(url, _bytes);
    expect(await FeedIconStore(dir: icons, legacyDir: covers).read(url), _bytes);
    await covers.delete(recursive: true);
    expect(await FeedIconStore(dir: icons).read(url), _bytes);
    expect(hits, 0);
  });
}
