// Quick details' actions: Download is off for a book with no download link;
// a spinner while the manifest loads.

import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/ui/components/mini_detail_popover.dart';
import 'package:comiccatcher_flutter/ui/feed/quick_details.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

FeedItem _book({String? download, bool manifest = false}) => FeedItem(
      type: ItemType.book,
      title: 'A Book',
      identifier: 'a',
      downloadUrl: download,
      rawPub: Publication.fromJson({
        'metadata': const {'title': 'A Book'},
        if (manifest) 'links': const [{'href': '/pub/a', 'type': 'application/opds-publication+json'}],
      }),
    );

/// A loader whose manifest arrives when [manifest] completes.
class _PendingLoader extends FeedLoader {
  final manifest = Completer<Publication>();
  _PendingLoader() : super(Dio());

  @override
  Future<Publication> getPublication(String url, {bool forceRefresh = false}) => manifest.future;
}

Future<void> _pump(WidgetTester tester, FeedItem item, {FeedLoader? loader}) => tester.pumpWidget(MaterialApp(
      home: Material(
        child: QuickDetails(
          key: ObjectKey(item),
          item: item,
          baseUrl: 'http://s/opds',
          loader: loader ?? FeedLoader(Dio()),
          colors: AppTheme.fromName('dark').colors,
          arrowSide: 'left',
          arrowPos: 0.5,
          close: () {},
          onDetails: () {},
          onSelect: () {},
          onDownload: (_) {},
        ),
      ),
    ));

Future<PopoverAction> _download(WidgetTester tester, FeedItem item) async {
  await _pump(tester, item);
  return tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover)).actions.firstWhere((a) => a.tooltip == 'Download');
}

void main() {
  testWidgets('Download is on with a link, off without one', (tester) async {
    expect((await _download(tester, _book(download: 'http://s/dl/a'))).enabled, isTrue);
    expect((await _download(tester, _book())).enabled, isFalse);
  });

  testWidgets('a spinner while the manifest loads, gone once it has (or failed)', (tester) async {
    bool loading() => tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover)).loading;
    await _pump(tester, _book());
    expect(loading(), isFalse, reason: 'no manifest to load');

    for (final fail in [false, true]) {
      final loader = _PendingLoader();
      await _pump(tester, _book(manifest: true), loader: loader);
      expect(loading(), isTrue);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      fail
          ? loader.manifest.completeError(Exception('offline'))
          : loader.manifest.complete(Publication.fromJson(const {'metadata': {'title': 'A Book'}}));
      await tester.pump();
      expect(loading(), isFalse, reason: fail ? 'failed' : 'loaded');
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('folders have no quick details', () {
    expect(hasQuickDetails(_book()), isTrue);
    expect(hasQuickDetails(const FeedItem(type: ItemType.folder, title: 'F', identifier: 'f')), isFalse);
    expect(hasQuickDetails(null), isFalse);
  });
}
