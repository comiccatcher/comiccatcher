// Tests for data/images/cover_cache.dart (network faked, temp disk cache).

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves bytes per URL; each request waits on its own gate if one is set.
class FakeImages implements HttpClientAdapter {
  final Map<String, List<int>> images;
  final Map<String, Completer<void>> gates = {};
  final List<String> started = [];
  final List<String> cancelled = [];

  /// Answers "still being made" (202 with this Retry-After) so many times
  /// per URL before the image.
  final Map<String, int> pending = {};
  String retryAfter = '0';
  FakeImages(this.images);

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    final url = o.uri.toString();
    started.add(url);
    final gate = gates[url];
    if (gate != null) {
      var wasCancelled = false;
      await Future.any([
        gate.future,
        if (cancelFuture != null) cancelFuture.then((_) => wasCancelled = true),
      ]);
      if (wasCancelled) {
        cancelled.add(url);
        throw DioException.requestCancelled(requestOptions: o, reason: 'cancelled');
      }
    }
    if ((pending[url] ?? 0) > 0) {
      pending[url] = pending[url]! - 1;
      return ResponseBody.fromBytes(const [], 202, headers: {
        HttpHeaders.retryAfterHeader: [retryAfter],
      });
    }
    final data = images[url];
    if (data == null) return ResponseBody.fromString('', 404);
    return ResponseBody.fromBytes(data, 200);
  }

  @override
  void close({bool force = false}) {}
}

CoverCache _cache(FakeImages net, {Directory? dir, int budget = kCoverMemoryBudgetBytes, int maxConcurrent = 4}) =>
    CoverCache(Dio()..httpClientAdapter = net, diskDir: dir, memoryBudgetBytes: budget, maxConcurrent: maxConcurrent);

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('cover_cache_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('disk path matches the Python layout', () {
    final hash = sha256.convert(utf8.encode('http://s/c.jpg')).toString();
    expect(diskFileFor(tmp, 'http://s/c.jpg').path, '${tmp.path}/${hash.substring(0, 2)}/$hash');
  });

  test('data URIs decode without network', () async {
    final net = FakeImages({});
    final r = _cache(net).request('data:image/png;base64,${base64.encode([1, 2, 3])}');
    expect(await r.bytes, [1, 2, 3]);
    expect(net.started, isEmpty);
    expect(decodeDataUri('data:image/svg+xml,<svg/>'), isNull);
  });

  test('network fetch is written to disk and memory', () async {
    final net = FakeImages({'http://s/a': [7, 8]});
    final c = _cache(net, dir: tmp);
    expect(await c.request('http://s/a').bytes, [7, 8]);
    expect(diskFileFor(tmp, 'http://s/a').readAsBytesSync(), [7, 8]);
    expect(c.peek('http://s/a'), [7, 8]);

    // A fresh cache (new app run) reads the disk copy.
    final net2 = FakeImages({});
    expect(await _cache(net2, dir: tmp).request('http://s/a').bytes, [7, 8]);
    expect(net2.started, isEmpty);
  });

  test('failures resolve to null', () async {
    expect(await _cache(FakeImages({})).request('http://s/missing').bytes, isNull);
  });

  group('a cover the server is still making (202 Accepted)', () {
    test('is asked for again until it comes', () async {
      final net = FakeImages({'http://s/a': [5]})..pending['http://s/a'] = 2;
      expect(await _cache(net).request('http://s/a').bytes, [5]);
      expect(net.started, ['http://s/a', 'http://s/a', 'http://s/a']);
    });

    test('is given up after so many tries', () async {
      final net = FakeImages({'http://s/a': [5]})..pending['http://s/a'] = 99;
      final c = _cache(net);
      expect(await c.request('http://s/a').bytes, isNull);
      expect(net.started, hasLength(kCoverPendingTries));
      await Future<void>.delayed(Duration.zero);
      expect(c.pending.value, 0);
    });

    test('waits without its slot: other covers load meanwhile', () async {
      final net = FakeImages({'http://s/a': [1], 'http://s/b': [2]})
        ..pending['http://s/a'] = 1
        ..retryAfter = '1';
      final c = _cache(net, maxConcurrent: 1);
      final a = c.request('http://s/a');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(await c.request('http://s/b').bytes.timeout(const Duration(milliseconds: 500)), [2]);
      expect(await a.bytes, [1]);
      expect(net.started, ['http://s/a', 'http://s/b', 'http://s/a']);
    });

    test('released while waiting: not asked for again', () async {
      final net = FakeImages({'http://s/a': [1]})
        ..pending['http://s/a'] = 1
        ..retryAfter = '1';
      final c = _cache(net);
      final a = c.request('http://s/a');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      a.release();
      expect(await a.bytes, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(net.started, ['http://s/a']);
      expect(c.pending.value, 0);
    });

    test("Retry-After: its seconds, capped; the default when absent or a date", () {
      expect(coverRetryAfter('5'), const Duration(seconds: 5));
      expect(coverRetryAfter('3600'), kCoverPendingMaxWait);
      expect(coverRetryAfter(null), kCoverPendingWait);
      expect(coverRetryAfter('Wed, 21 Oct 2026 07:28:00 GMT'), kCoverPendingWait);
    });
  });

  test('concurrent requests share one download', () async {
    final net = FakeImages({'http://s/a': [1]})..gates['http://s/a'] = Completer();
    final c = _cache(net);
    final r1 = c.request('http://s/a');
    final r2 = c.request('http://s/a');
    net.gates['http://s/a']!.complete();
    expect(await r1.bytes, [1]);
    expect(await r2.bytes, [1]);
    expect(net.started, ['http://s/a']);
  });

  test('downloads are capped; the newest waiting request starts next', () async {
    final urls = ['http://s/1', 'http://s/2', 'http://s/3', 'http://s/4'];
    final net = FakeImages({for (final u in urls) u: [1]});
    for (final u in urls) {
      net.gates[u] = Completer();
    }
    final c = _cache(net, maxConcurrent: 1);
    final reqs = [for (final u in urls) c.request(u)];
    await Future<void>.delayed(Duration.zero);
    expect(c.running, 1);
    expect(c.waiting, 3);
    net.gates['http://s/1']!.complete();
    await reqs[0].bytes;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(net.started, ['http://s/1', 'http://s/4']);
  });

  test('releasing a waiting request drops it without a download', () async {
    final net = FakeImages({'http://s/1': [1], 'http://s/2': [2]})..gates['http://s/1'] = Completer();
    final c = _cache(net, maxConcurrent: 1);
    c.request('http://s/1');
    final r2 = c.request('http://s/2');
    r2.release();
    expect(await r2.bytes, isNull);
    net.gates['http://s/1']!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(net.started, ['http://s/1']);
  });

  test('releasing a running request cancels it only when nobody else waits', () async {
    final net = FakeImages({'http://s/a': [1]})..gates['http://s/a'] = Completer();
    final c = _cache(net);
    final r1 = c.request('http://s/a');
    final r2 = c.request('http://s/a');
    await Future<void>.delayed(Duration.zero);
    r1.release();
    await Future<void>.delayed(Duration.zero);
    expect(net.cancelled, isEmpty);
    r2.release();
    expect(await r2.bytes, isNull);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(net.cancelled, ['http://s/a']);
    expect(c.peek('http://s/a'), isNull);
  });

  test('pending counts covers until they load, fail or are released', () async {
    final net = FakeImages({'http://s/a': [1], 'http://s/b': [2]})
      ..gates['http://s/a'] = Completer()
      ..gates['http://s/b'] = Completer();
    final c = _cache(net);
    // The count is told in a microtask after the change that made it.
    Future<void> settle() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }
    expect(c.pending.value, 0);
    final a = c.request('http://s/a');
    c.request('http://s/a');
    final b = c.request('http://s/b');
    expect(c.pending.value, 0, reason: 'told after the requests, not during them');
    await settle();
    expect(c.pending.value, 2, reason: 'one per cover, however many cards want it');
    c.request('http://s/missing');
    await settle();
    expect(c.pending.value, 3);
    net.gates['http://s/a']!.complete();
    await a.bytes;
    await settle();
    expect(c.pending.value, 1, reason: 'loaded, and the missing one failed');
    b.release();
    await settle();
    expect(c.pending.value, 0, reason: 'released before it loaded');
    c.request('http://s/a');
    await settle();
    expect(c.pending.value, 0, reason: 'already in memory');
  });

  test('pending is told once per batch of requests', () async {
    final c = _cache(FakeImages({})..gates['http://s/a'] = Completer()..gates['http://s/b'] = Completer());
    var told = 0;
    c.pending.addListener(() => told++);
    c.request('http://s/a');
    c.request('http://s/b');
    await Future<void>.delayed(Duration.zero);
    expect(told, 1);
    expect(c.pending.value, 2);
  });

  test('memory cache is bounded by bytes, least recently used first', () async {
    final net = FakeImages({'http://s/a': [1, 1], 'http://s/b': [2, 2], 'http://s/c': [3, 3]});
    final c = _cache(net, budget: 4);
    await c.request('http://s/a').bytes;
    await c.request('http://s/b').bytes;
    c.peek('http://s/a'); // a is now most recent
    await c.request('http://s/c').bytes;
    expect(c.peek('http://s/a'), isNotNull);
    expect(c.peek('http://s/b'), isNull);
  });
}
