// TV mode's setup-from-another-device screen, with its server on the
// loopback address. Made-up catalogs and fake credentials.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:comiccatcher_flutter/l10n/l10n.dart' show AppLocalizations;
import 'package:comiccatcher_flutter/l10n/app_localizations_en.dart';
import 'package:comiccatcher_flutter/data/feed/feed_save.dart';
import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/data/setup/setup_server.dart';
import 'package:comiccatcher_flutter/ui/screens/tv_setup_screen.dart';
import 'package:dio/dio.dart' show Dio;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

class _NoIcons extends FeedIconStore {
  @override
  Future<void> fetchIfMissing(String url, Dio dio) async {}
}

late AppDatabase _db;

Future<void> _pump(WidgetTester tester, {AppLocalizations? language}) async {
  // Widget tests answer every HttpClient request themselves (with an
  // error); these talk to the real server on the loopback address.
  final overrides = HttpOverrides.current;
  HttpOverrides.global = null;
  addTearDown(() => HttpOverrides.global = overrides);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  _db = AppDatabase(NativeDatabase.memory());
  addTearDown(_db.close);
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(_db),
      feedIconStoreProvider.overrideWithValue(_NoIcons()),
    ],
    child: MaterialApp(
      localizationsDelegates: [
        if (language != null) _Language(language),
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => TvSetupScreen(host: () async => '127.0.0.1'))),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await _settle(tester);
}

/// Lets the real sockets and the database run.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// [reply]'s answer, running frames meanwhile (the server answers in
/// them).
Future<String> _reply(WidgetTester tester, Future<String> reply) async {
  var done = false;
  reply.whenComplete(() => done = true).ignore();
  for (var i = 0; i < 200 && !done; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 20));
  }
  return (await tester.runAsync(() => reply))!;
}

String _address(WidgetTester tester) => tester.widget<SelectableText>(find.byKey(const Key('setup-address'))).data!;

/// Sends the add form as a browser would; the reply comes once the TV
/// answers.
Future<String> _send(String address, Map<String, String> fields) async {
  final client = HttpClient();
  final req = await client.postUrl(Uri.parse('${address}save'));
  req.headers.contentType = ContentType('application', 'x-www-form-urlencoded');
  req.write(Uri(queryParameters: fields).query);
  final res = await req.close();
  final body = await res.transform(utf8.decoder).join();
  client.close();
  return body;
}

/// A language given to the app, whatever the locale.
class _Language extends LocalizationsDelegate<AppLocalizations> {
  final AppLocalizations language;
  const _Language(this.language);
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) => SynchronousFuture(language);
  @override
  bool shouldReload(_Language old) => old.language != language;
}

/// A stand-in language for the page.
class _OtherLanguage extends AppLocalizationsEn {
  _OtherLanguage() : super('fr');
  @override
  String get setupPageCatalogs => 'Catalogues';
}

/// The page at [address], as a browser gets it.
Future<String> _page(String address) async {
  final client = HttpClient();
  final res = await (await client.getUrl(Uri.parse(address))).close();
  final body = await res.transform(utf8.decoder).join();
  client.close();
  return body;
}

void main() {
  testWidgets("the page is in the app's language (the TV's), not the phone's", (tester) async {
    await _pump(tester, language: _OtherLanguage());
    late Future<String> reply;
    await tester.runAsync(() async {
      reply = _page(_address(tester));
    });
    final page = await _reply(tester, reply);
    expect(page, contains('<html lang="fr">'));
    expect(page, contains('<h1>Catalogues</h1>'));
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
  });

  testWidgets("the page's address and its QR code; the unencrypted warning", (tester) async {
    await _pump(tester);
    final address = _address(tester);
    expect(address, matches(RegExp(r'^http://127\.0\.0\.1:\d+/[a-z2-9]{8}/$')));
    expect(tester.widget<QrImageView>(find.byType(QrImageView)), isNotNull);
    expect(find.text(en.tvSetupUnencrypted), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
  });

  testWidgets('a change from the page is asked, Accept focused: Enter saves it', (tester) async {
    await _pump(tester);
    late Future<String> reply;
    await tester.runAsync(() async {
      reply = _send(_address(tester), {'name': 'Invented Comics', 'url': 'http://catalog.example.test/opds'});
    });
    await _settle(tester);
    expect(find.text('Add the catalog "Invented Comics" (http://catalog.example.test/opds)?'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).focusNode!.hasPrimaryFocus, isTrue);
    expect(await tester.runAsync(() => _db.watchAllFeeds().first), isEmpty, reason: 'not before Accept');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(await _reply(tester, reply), contains('Saved'));
    final feeds = (await tester.runAsync(() => _db.watchAllFeeds().first))!;
    expect(feeds.single.name, 'Invented Comics');
    expect(find.byKey(const Key('setup-question')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
  });

  testWidgets('Back with a change asked rejects it (the screen stays); then Back leaves and the server stops',
      (tester) async {
    await _pump(tester);
    final address = _address(tester);
    late Future<String> reply;
    await tester.runAsync(() async {
      reply = _send(address, {'name': 'Unwanted', 'url': 'http://x.example.test/opds'});
    });
    await _settle(tester);
    expect(find.byKey(const Key('setup-question')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(await _reply(tester, reply), contains('declined'));
    expect(find.byType(TvSetupScreen), findsOneWidget);
    expect(await tester.runAsync(() => _db.watchAllFeeds().first), isEmpty);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1)); // the page's closing
    await _settle(tester);
    expect(find.byType(TvSetupScreen), findsNothing);
    final port = Uri.parse(address).port;
    final refused = await tester.runAsync(() => Socket.connect(InternetAddress.loopbackIPv4, port).then((s) {
          s.destroy();
          return false;
        }, onError: (_) => true));
    expect(refused, isTrue, reason: 'the server stopped with the screen');
  });

  test('how each change reads on the TV', () {
    final existing = Feed(
      id: 'f1',
      name: 'Old Shelf',
      url: 'http://old.example.test/opds',
      authType: 'none',
      verifySsl: true,
      pagingMode: 'scrolled',
      skipDetailView: false,
      searchHistory: kEmptyJsonList,
      pinnedSearches: kEmptyJsonList,
      customHeaders: kEmptyJsonObject,
    );
    expect(setupChangeQuestion(en, SetupDelete(existing)), 'Delete the catalog "Old Shelf"?');
    expect(
        setupChangeQuestion(en, SetupSave(_named('New Shelf'), existing: existing)),
        'Save the changes to "Old Shelf" (renamed "New Shelf")?');
    expect(setupChangeQuestion(en, SetupSave(_named('Old Shelf'), existing: existing)),
        'Save the changes to "Old Shelf"?');
  });
}

/// A draft with only a name and an address.
FeedDraft _named(String name) => FeedDraft(name: name, url: 'http://new.example.test/opds', pagingMode: 'scrolled');
