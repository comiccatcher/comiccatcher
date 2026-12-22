// Settings' Clear Image Cache / Clear Data Cache reach every catalog's
// cover cache and feed loader (one per set of credentials).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:comiccatcher_flutter/data/opds/opds_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _a = FeedAuth(authType: 'none', verifySsl: true);
const _b = FeedAuth(authType: 'bearer', bearerToken: 't', verifySsl: true);

class _Feeds implements HttpClientAdapter {
  int requests = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async =>
      (requests++, ResponseBody.fromString(jsonEncode({'metadata': {'title': 'T'}}), 200, headers: {
        Headers.contentTypeHeader: ['application/opds+json'],
      })).$2;

  @override
  void close({bool force = false}) {}
}

void main() {
  test("every catalog's cover cache is emptied, memory and disk", () async {
    final dir = await Directory.systemTemp.createTemp('covers');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    final container = ProviderContainer(overrides: [coverDiskDirProvider.overrideWithValue(dir)]);
    addTearDown(container.dispose);
    final one = container.read(coverCacheProvider(_a));
    final two = container.read(coverCacheProvider(_b));
    expect(container.read(liveCoverCachesProvider), {one, two});

    await one.store('http://s/c1.jpg', Uint8List.fromList([1, 2, 3]));
    await two.store('http://t/c2.jpg', Uint8List.fromList([4, 5]));
    expect(dir.listSync(recursive: true).whereType<File>(), hasLength(2));

    await clearCoverCaches(container.read(liveCoverCachesProvider), dir);
    expect(one.peek('http://s/c1.jpg'), isNull);
    expect(two.peek('http://t/c2.jpg'), isNull);
    expect(await dir.exists(), isFalse);
  });

  test('a disposed catalog leaves the list', () {
    final container = ProviderContainer();
    final loader = container.read(feedLoaderProvider(_a));
    expect(container.read(liveFeedLoadersProvider), {loader});
    container.invalidate(feedLoaderProvider(_a));
    container.read(feedLoaderProvider(_b));
    expect(container.read(liveFeedLoadersProvider), isNot(contains(loader)));
    container.dispose();
  });

  test("every feed loader's feeds and manifests are emptied", () async {
    final server = _Feeds();
    final one = FeedLoader(Dio()..httpClientAdapter = server);
    final two = FeedLoader(Dio()..httpClientAdapter = server);
    await one.getFeed('http://s/feed');
    await two.getPublication('http://t/pub');
    await two.getPublication('http://t/pub');
    expect(server.requests, 2, reason: 'the manifest came from the cache the second time');

    clearFeedCaches([one, two]);
    expect(one.isCached('http://s/feed'), isFalse);
    await two.getPublication('http://t/pub');
    expect(server.requests, 3);
  });
}
