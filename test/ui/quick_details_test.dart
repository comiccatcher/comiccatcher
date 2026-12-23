// Quick details' actions: Download is off for a book with no download link.

import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/ui/components/mini_detail_popover.dart';
import 'package:comiccatcher_flutter/ui/feed/quick_details.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

FeedItem _book({String? download}) => FeedItem(
      type: ItemType.book,
      title: 'A Book',
      identifier: 'a',
      downloadUrl: download,
      rawPub: Publication.fromJson(const {'metadata': {'title': 'A Book'}}),
    );

Future<PopoverAction> _download(WidgetTester tester, FeedItem item) async {
  await tester.pumpWidget(MaterialApp(
    home: Material(
      child: QuickDetails(
        key: ObjectKey(item),
        item: item,
        baseUrl: 'http://s/opds',
        loader: FeedLoader(Dio()),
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
  return tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover)).actions.firstWhere((a) => a.tooltip == 'Download');
}

void main() {
  testWidgets('Download is on with a link, off without one', (tester) async {
    expect((await _download(tester, _book(download: 'http://s/dl/a'))).enabled, isTrue);
    expect((await _download(tester, _book())).enabled, isFalse);
  });

  test('folders have no quick details', () {
    expect(hasQuickDetails(_book()), isTrue);
    expect(hasQuickDetails(const FeedItem(type: ItemType.folder, title: 'F', identifier: 'f')), isFalse);
    expect(hasQuickDetails(null), isFalse);
  });
}
