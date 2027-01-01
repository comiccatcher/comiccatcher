// The feed list's keys (Python FeedListView eventFilter / keyPressEvent):
// Up / Down and Page Up / Down move the current feed, Enter opens it, A adds
// a feed.

import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/data/opds/opds_providers.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_card.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_space.dart';
import 'package:comiccatcher_flutter/ui/components/help_popover.dart' show HelpSection;
import 'package:comiccatcher_flutter/ui/keys/view_help.dart';
import 'package:comiccatcher_flutter/ui/screens/feeds_tab.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

const _feedCount = 30;

Feed _feed(int i) => Feed(
      id: 'f$i',
      searchHistory: kEmptyJsonList,
      pinnedSearches: kEmptyJsonList,
      customHeaders: kEmptyJsonObject,
      collapsedGroups: kEmptyJsonList,
      labelFocus: kLabelFocusSent,
      layout: kCatalogLayoutCards,
      name: 'Feed $i',
      url: 'http://s$i/opds',
      authType: 'none',
      verifySsl: true,
      pagingMode: 'scrolled',
      skipDetailView: false,
    );

/// No server: every request fails.
class _Offline implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async =>
      ResponseBody.fromString('', 404);

  @override
  void close({bool force = false}) {}
}

Future<void> _pump(WidgetTester tester, {AppMode mode = AppMode.desktop}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1000, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      appModeProvider.overrideWithValue(mode),
      feedsStreamProvider.overrideWith((ref) => Stream.value([for (var i = 0; i < _feedCount; i++) _feed(i)])),
      appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
      appDataDirProvider.overrideWith((ref) async => '/nonexistent'),
      feedLoaderProvider.overrideWith((ref, auth) => FeedLoader(Dio()..httpClientAdapter = _Offline())),
      coverCacheProvider.overrideWith((ref, auth) => CoverCache(Dio()..httpClientAdapter = _Offline())),
    ],
    child: const MaterialApp(home: FeedsListScreen()),
  ));
  await tester.pump();
  await tester.pump();
}

/// The feed whose card shows the cursor's ring.
String? _current(WidgetTester tester) {
  final ring = cardOutline(const {'brand_primary': Color(0xFF000000)}, atCursor: true).width;
  for (final card in tester.widgetList<Card>(find.byType(Card))) {
    final side = (card.shape! as RoundedRectangleBorder).side;
    if (side.width == ring) {
      return tester
          .widget<Text>(find.descendant(of: find.byWidget(card), matching: find.byType(Text)).first)
          .data;
    }
  }
  return null;
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no feed marked until the keys move; Down / Up move the current one, Page Down by a screenful',
      (tester) async {
    await _pump(tester);
    expect(_current(tester), isNull, reason: 'unmarked, as the catalog cards');
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(_current(tester), 'Feed 1', reason: 'from the first');
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(_current(tester), 'Feed 2');
    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(_current(tester), 'Feed 1');
    await _key(tester, LogicalKeyboardKey.arrowUp);
    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(_current(tester), 'Feed 0', reason: 'it stops at the top');
    await _key(tester, LogicalKeyboardKey.pageDown);
    final paged = int.parse(_current(tester)!.split(' ').last);
    expect(paged, greaterThan(1));
    expect(find.text('Feed $paged').hitTestable(), findsOneWidget, reason: 'brought into view');
    for (var i = 0; i < _feedCount; i++) {
      await _key(tester, LogicalKeyboardKey.pageDown);
    }
    expect(_current(tester), 'Feed ${_feedCount - 1}', reason: 'it stops at the end');
    expect(find.text('Feed ${_feedCount - 1}').hitTestable(), findsOneWidget);
  });

  testWidgets("a pointer's press or scroll unmarks it (it stays current); the keys mark it again", (tester) async {
    await _pump(tester);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(_current(tester), 'Feed 1');
    final gesture = await tester.startGesture(tester.getCenter(find.text('Feed 3')), kind: PointerDeviceKind.mouse);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(_current(tester), isNull);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(_current(tester), 'Feed 2', reason: 'on from where it was');
    final mouse = TestPointer(9, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(tester.getCenter(find.text('Feed 0'))));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 20)));
    await tester.pumpAndSettle();
    expect(_current(tester), isNull, reason: 'a scroll');
  });

  testWidgets("Enter opens the current feed's catalog", (tester) async {
    await _pump(tester);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.widget<FeedSpace>(find.byType(FeedSpace)).feed.name, 'Feed 1');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('A opens Add New Catalog; the help lists the keys', (tester) async {
    await _pump(tester);
    final help = tester.widget<ViewHelp>(find.byType(ViewHelp));
    // Records hold their key lists by identity: compare what they say.
    String said(List<HelpSection> sections) => [for (final (title, keys) in sections) '$title: $keys'].join('; ');
    expect(said(help.sections), said(feedListHelp(en)));
    await _key(tester, LogicalKeyboardKey.keyA);
    expect(find.text(en.catalogAddTitle), findsOneWidget);
  });

  testWidgets('on touch no feed is marked (there is no keyboard cursor)', (tester) async {
    await _pump(tester, mode: AppMode.touch);
    expect(_current(tester), isNull);
  });
}
