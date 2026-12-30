import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/api/download_manager.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/downloads_button.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

/// A server that never answers: a download started stays under way.
class _Hanging implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) {
    requests.add(o);
    return Completer<ResponseBody>().future;
  }

  @override
  void close({bool force = false}) {}
}

DownloadTask _task(String id, String status, {double progress = 0, String? error}) =>
    DownloadTask(bookId: id, title: 'Book $id', url: 'http://s/dl/$id', status: status, progress: progress, error: error,
        headers: {'Authorization': 'Bearer t'});

late DownloadManager _manager;
late _Hanging _server;

/// A header with the downloads button; [tasks] already in the manager, in
/// the order they were started.
Future<void> _pump(WidgetTester tester, List<DownloadTask> tasks, {Size size = const Size(1600, 1000)}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final dir = Directory.systemTemp.createTempSync('cc_dl_button');
  addTearDown(() => dir.deleteSync(recursive: true));
  _server = _Hanging();
  _manager = DownloadManager(dio: Dio()..httpClientAdapter = _server, downloadDirectory: dir.path);
  for (final t in tasks) {
    _manager.tasks[t.bookId] = t;
  }
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      downloadManagerProvider.overrideWithValue(_manager),
    ],
    child: MaterialApp(home: Scaffold(appBar: AppBar(actions: const [DownloadsButton()]))),
  ));
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byTooltip(en.downloadsTitle));
  // A download under way animates: no settling.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// The titles listed, top to bottom.
List<String> _titles(WidgetTester tester) => tester
    .widgetList<Text>(find.textContaining('Book '))
    .map((t) => t.data!)
    .toList();

void main() {
  testWidgets('no downloads, no button', (tester) async {
    await _pump(tester, []);
    expect(find.byTooltip(en.downloadsTitle), findsNothing);
  });

  testWidgets('the badge counts the downloads under way', (tester) async {
    await _pump(tester, [
      _task('1', kStatusDownloading, progress: 0.5),
      _task('2', kStatusPending),
      _task('3', kStatusCompleted, progress: 1),
    ]);
    expect(find.byTooltip(en.downloadsTitle), findsOneWidget);
    expect(find.descendant(of: find.byType(Badge), matching: find.text('2')), findsOneWidget);
  });

  testWidgets('only finished downloads: the button, without a count', (tester) async {
    await _pump(tester, [_task('1', kStatusCompleted, progress: 1)]);
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
  });

  for (final size in const {'desktop': Size(1600, 1000), 'phone': Size(390, 844)}.entries) {
    testWidgets('the list: newest first, status and percentage (${size.key})', (tester) async {
      await _pump(tester, [
        _task('1', kStatusCompleted, progress: 1),
        _task('2', kStatusDownloading, progress: 0.42),
      ], size: size.value);
      await _open(tester);
      expect(find.text(en.downloadsTitle), findsWidgets);
      expect(_titles(tester), ['Book 2', 'Book 1']);
      expect(find.text('42%'), findsOneWidget);
      expect(find.text(kStatusCompleted), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('x cancels a download under way, and removes one that is over', (tester) async {
    await _pump(tester, [
      _task('1', kStatusCompleted, progress: 1),
      _task('2', kStatusDownloading, progress: 0.4),
    ]);
    await _open(tester);
    await tester.tap(find.byTooltip(en.downloadsCancel));
    await tester.pumpAndSettle();
    expect(_manager.tasks['2']!.status, kStatusCancelled);
    await tester.tap(find.byTooltip(en.downloadsRemove).last);
    await tester.pumpAndSettle();
    expect(_manager.tasks.containsKey('1'), isFalse);
  });

  testWidgets('Clear Completed removes the finished, keeps those under way', (tester) async {
    await _pump(tester, [
      _task('1', kStatusCompleted, progress: 1),
      _task('2', kStatusFailed, error: 'boom'),
      _task('3', kStatusCancelled),
      _task('4', kStatusDownloading, progress: 0.1),
    ]);
    await _open(tester);
    await tester.tap(find.text(en.downloadsClearCompleted));
    await tester.pump();
    expect(_manager.tasks.keys, ['4']);
    expect(_titles(tester), ['Book 4']);
  });

  // The header's button goes with the last download: the panel too.
  for (final size in {'popover': const Size(1600, 1000), 'bottom sheet': const Size(400, 800)}.entries) {
    testWidgets('emptied by Clear Completed, the list closes (${size.key})', (tester) async {
      await _pump(tester, [_task('1', kStatusCompleted, progress: 1)], size: size.value);
      await _open(tester);
      await tester.tap(find.text(en.downloadsClearCompleted));
      await tester.pumpAndSettle();
      expect(find.text(en.downloadsClearCompleted), findsNothing);
      expect(find.byTooltip(en.downloadsTitle), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the last download removed: the list closes', (tester) async {
    await _pump(tester, [_task('1', kStatusFailed, error: 'boom')]);
    await _open(tester);
    await tester.tap(find.byTooltip(en.downloadsRemove));
    await tester.pumpAndSettle();
    expect(find.text(en.downloadsClearCompleted), findsNothing);
  });

  testWidgets('a failure shows its error, and Retry starts it again with its headers', (tester) async {
    await _pump(tester, [_task('1', kStatusFailed, error: 'Server said no')]);
    await _open(tester);
    expect(find.text('Server said no'), findsOneWidget);
    await tester.tap(find.text(en.commonRetry));
    // The request goes out a few steps later.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(isActiveDownload(_manager.tasks['1']!), isTrue);
    expect(_server.requests.single.headers['Authorization'], 'Bearer t');
    _manager.cancelDownload('1');
  });
}
