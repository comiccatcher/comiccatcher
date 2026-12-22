// flush(): the debounced progress update can be sent at once, so a page
// that shows progress reads back what the reader last saved.

import 'dart:async';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/api/progression_sync.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Server implements HttpClientAdapter {
  final List<String> puts = [];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    if (o.method == 'PUT') puts.add(o.uri.toString());
    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('flush sends the waiting update now, once', () async {
    final server = _Server();
    final sync = ProgressionSync(Dio()..httpClientAdapter = server, 'device-1');
    sync.updateProgression(endpoint: 'http://s/prog', headers: const {}, fraction: 0.5, position: 3);
    expect(server.puts, isEmpty, reason: 'debounced');
    await sync.flush().timeout(const Duration(seconds: 2));
    expect(server.puts, ['http://s/prog']);
    // The debounce timer was cancelled: no second send.
    await Future<void>.delayed(const Duration(milliseconds: ProgressionSync.kSyncDebounceMs + 200));
    expect(server.puts, hasLength(1));
  });

  test('flush with nothing waiting completes at once', () async {
    final sync = ProgressionSync(Dio()..httpClientAdapter = _Server(), 'device-1');
    await sync.flush().timeout(const Duration(seconds: 1));
  });

  test('without flush the update still goes after the debounce', () async {
    final server = _Server();
    final sync = ProgressionSync(Dio()..httpClientAdapter = server, 'device-1');
    sync.updateProgression(endpoint: 'http://s/prog', headers: const {}, fraction: 0.5);
    await Future<void>.delayed(const Duration(milliseconds: ProgressionSync.kSyncDebounceMs + 300));
    expect(server.puts, ['http://s/prog']);
  });
}
