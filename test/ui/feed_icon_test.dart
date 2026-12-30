// The catalog icon widget and the folder art that carries it.

import 'dart:convert';

import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_card.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_icon.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A 1x1 PNG.
final _png = base64.decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
const String _iconUrl = 'http://s/icon.png';
final Map<String, Color> _colors = AppTheme.fromName('dark').colors;

Finder _generic() => find.byWidgetPredicate((w) => w is AppIcon && w.name == 'feeds');

late FeedIconStore cache;

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(ProviderScope(
      overrides: [feedIconStoreProvider.overrideWithValue(cache)],
      child: MaterialApp(home: Scaffold(body: Center(child: child))),
    ));

void main() {
  setUp(() => cache = FeedIconStore());

  testWidgets('no icon: the generic catalog icon, at the size asked', (tester) async {
    await _pump(tester, FeedIconImage(url: null, size: 48, fallbackColor: Colors.red));
    expect(_generic(), findsOneWidget);
    expect(tester.getSize(find.byType(FeedIconImage)), const Size(48, 48));
  });

  testWidgets('a cached icon is shown, fitted in the square', (tester) async {
    await cache.store(_iconUrl, _png);
    await _pump(tester, FeedIconImage(url: _iconUrl, size: 24, fallbackColor: Colors.red));
    expect(_generic(), findsNothing);
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
    expect(tester.getSize(find.byType(FeedIconImage)), const Size(24, 24));
  });

  testWidgets('an icon that does not decode falls back to the generic one', (tester) async {
    await cache.store(_iconUrl, utf8.encode('not an image'));
    await _pump(tester, FeedIconImage(url: _iconUrl, size: 24, fallbackColor: Colors.red));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    expect(_generic(), findsOneWidget);
  });

  testWidgets('an icon not stored: the generic one, and nothing is fetched; it shows once stored', (tester) async {
    await _pump(tester, FeedIconImage(url: _iconUrl, size: 24, fallbackColor: Colors.red));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(_generic(), findsOneWidget);
    // Stored later (a visit fetched it): the icon on screen picks it up.
    await tester.runAsync(() => cache.store(_iconUrl, _png));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(_generic(), findsNothing);
  });

  group('folder cards (Python draw_folder_stack)', () {
    // Images already cached, so nothing goes to the network.
    late CoverCache covers;
    setUp(() async {
      covers = CoverCache(Dio());
      await cache.store(_iconUrl, _png);
      await covers.store('http://s/thumb.jpg', _png);
    });
    final metrics = CardMetrics.of(1.0, showLabels: true);
    Widget card(String? cover) => FeedCard(
          item: FeedItem(type: ItemType.folder, title: 'Series', identifier: 's', coverUrl: cover),
          metrics: metrics,
          covers: covers,
          colors: _colors,
          brandingUrl: _iconUrl,
        );

    testWidgets('no thumbnail: folder art with the catalog icon, no corner badge', (tester) async {
      await _pump(tester, card(null));
      expect(find.byWidgetPredicate((w) => w is AppIcon && w.name == 'folder'), findsOneWidget);
      final brand = tester.widget<FeedIconImage>(find.byType(FeedIconImage));
      expect(brand.url, _iconUrl);
      // A third of the folder, centred and a little low.
      final folder = tester.getRect(find.byWidgetPredicate((w) => w is AppIcon && w.name == 'folder'));
      final logo = tester.getRect(find.byType(FeedIconImage));
      expect(logo.width, (folder.width * kFolderBrandingFraction).floorToDouble());
      expect(logo.center.dx, closeTo(folder.center.dx, 0.5));
      expect(logo.center.dy, closeTo(folder.center.dy + folder.height * kFolderBrandingDrop, 0.5));
      expect(find.byIcon(Icons.folder), findsNothing);
    });

    testWidgets('with a thumbnail: the corner badge', (tester) async {
      await _pump(tester, card('http://s/thumb.jpg'));
      expect(find.byIcon(Icons.folder), findsOneWidget);
    });
  });
}
