// The TV setup page's server, over the loopback address. Made-up catalogs
// and fake credentials.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:comiccatcher_flutter/data/setup/setup_server.dart';
import 'package:comiccatcher_flutter/l10n/app_localizations_en.dart';
import 'package:dio/dio.dart' show Dio;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoIcons extends FeedIconStore {
  @override
  Future<void> fetchIfMissing(String url, Dio dio) async {}
}

const _secret = 'not-a-real-password';

late AppDatabase db;
late SetupServer server;
final HttpClient client = HttpClient();

String _url(String path) => 'http://127.0.0.1:${server.port}$path';

Future<(int, String)> _get(String path) async {
  final res = await (await client.getUrl(Uri.parse(_url(path)))).close();
  return (res.statusCode, await res.transform(utf8.decoder).join());
}

Future<(int, String)> _post(String path, Map<String, String> fields) async {
  final req = await client.postUrl(Uri.parse(_url(path)));
  req.headers.contentType = ContentType('application', 'x-www-form-urlencoded');
  req.write(Uri(queryParameters: fields).query);
  final res = await req.close();
  return (res.statusCode, await res.transform(utf8.decoder).join());
}

void main() {
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.upsertFeed(const FeedsCompanion(
      id: Value('f1'),
      name: Value('Invented <Comics>'),
      url: Value('http://catalog.example.test/opds'),
      authType: Value(kAuthBasic),
      username: Value('reader'),
      password: Value(_secret),
    ));
    server = SetupServer(db: db, icons: _NoIcons());
    await server.start(bind: InternetAddress.loopbackIPv4, port: 0);
  });
  tearDown(() async {
    await server.stop();
    await db.close();
  });

  test("a one-time code: letters that can't be mistaken, new each session", () {
    expect(server.code, hasLength(kSetupCodeLength));
    expect(server.code.split('').every(kSetupCodeLetters.contains), isTrue);
    expect(SetupServer(db: db, icons: _NoIcons(), random: Random(1)).code,
        isNot(SetupServer(db: db, icons: _NoIcons(), random: Random(2)).code));
    expect(server.address('192.168.1.20'), 'http://192.168.1.20:${server.port}/${server.code}/');
  });

  test("the pages name the app and the device (escaped); the logo, when given, is served under the code", () async {
    expect((await _get('/${server.code}/$kSetupLogoPath')).$1, HttpStatus.notFound, reason: 'none given');
    expect((await _get('/${server.code}/')).$2, isNot(contains(kSetupLogoPath)));
    server.deviceName = 'Den <TV>';
    server.logo = Uint8List.fromList([1, 2, 3]);
    final (_, list) = await _get('/${server.code}/');
    expect(list, contains('Den &lt;TV&gt;'));
    expect(list, isNot(contains('<TV>')));
    expect(list, contains('ComicCatcher on Den &lt;TV&gt; asks'));
    expect(list, contains('src="/${server.code}/$kSetupLogoPath"'));
    final res = await (await client.getUrl(Uri.parse(_url('/${server.code}/$kSetupLogoPath')))).close();
    expect(res.headers.contentType?.mimeType, 'image/png');
    expect(await res.fold<List<int>>([], (a, b) => a..addAll(b)), [1, 2, 3]);
    expect((await _get('/wrongcode/$kSetupLogoPath')).$1, HttpStatus.notFound);
  });

  test("the pages are in the app's language (set by the TV), whatever the phone's", () async {
    server.l10n = _OtherLanguage();
    final (_, list) = await _get('/${server.code}/');
    expect(list, contains('<html lang="fr">'));
    expect(list, contains('<h1>Catalogues</h1>'));
    expect(list, contains('>Modifier</a>'));
    expect(list, isNot(contains('Add a catalog')));
    final (_, form) = await _get('/${server.code}/add');
    expect(form, contains('<h1>Ajouter un catalogue</h1>'));
    final (_, result) = await _post('/${server.code}/save', {'name': '', 'url': ''});
    expect(result, contains('Il faut un nom et une adresse.'));
  });

  test('without the code (or with a wrong one) nothing is served', () async {
    expect((await _get('/')).$1, HttpStatus.notFound);
    expect((await _get('/wrongcode/')).$1, HttpStatus.notFound);
    expect((await _post('/wrongcode/delete', {'id': 'f1'})).$1, HttpStatus.notFound);
    expect(await db.getFeedById('f1'), isNotNull);
  });

  test('the list and the edit form: names escaped, stored secrets never sent', () async {
    final (status, list) = await _get('/${server.code}/');
    expect(status, HttpStatus.ok);
    expect(list, contains('Invented &lt;Comics&gt;'));
    expect(list, isNot(contains('<Comics>')));
    final (_, form) = await _get('/${server.code}/edit/f1');
    expect(form, contains('value="reader"'));
    expect(form, isNot(contains(_secret)));
    expect(form, contains('(unchanged)'));
    // Each sign-in field in its method's section (the page shows the chosen one's).
    String section(String auth) {
      final at = form.indexOf('class="auth auth-$auth"');
      return form.substring(at, form.indexOf('</div>', at));
    }
    expect(section(kAuthBasic), allOf(contains('name="username"'), contains('name="password"')));
    expect(section(kAuthBearer), contains('name="token"'));
    expect(section(kAuthApiKey), contains('name="apikey"'));
  });

  test('the edit form in two groups, as the app\'s dialog: Connection (with Verify SSL and Custom Headers), then '
      'Browsing (with Layout and Label Focus, showing the saved choices)', () async {
    await db.setFeedLabelFocus('f1', kLabelFocusSeries);
    await db.setFeedLayout('f1', kCatalogLayoutLists);
    final (_, form) = await _get('/${server.code}/edit/f1');
    final groups = form.split('<fieldset>').skip(1).toList();
    expect(groups, hasLength(2));
    expect(groups[0], allOf(contains('<legend>Connection</legend>'), contains('name="url"'), contains('name="auth"'),
        contains('name="verify"'), contains('name="headers"')));
    expect(groups[1], allOf(contains('<legend>Browsing</legend>'), contains('name="paging"'), contains('name="skip"'),
        contains('name="focus"'), contains('name="layout"')));
    expect(groups[1], contains('<option value="$kLabelFocusSeries" selected>'));
    expect(groups[1], contains('<option value="$kCatalogLayoutLists" selected>'));
  });

  test('a save carries the Label Focus and Layout chosen; no layout sent is Mixed', () async {
    final change = server.changes.first;
    final reply = _post('/${server.code}/save', {
      'id': 'f1',
      'name': 'Invented Comics',
      'url': 'http://catalog.example.test/opds',
      'auth': kAuthNone,
      'focus': kLabelFocusSeries,
      'layout': kCatalogLayoutCards,
    });
    (await change).accept();
    await reply;
    expect((await db.getFeedById('f1'))!.labelFocus, kLabelFocusSeries);
    expect((await db.getFeedById('f1'))!.layout, kCatalogLayoutCards);
    final again = server.changes.first;
    final reply2 = _post('/${server.code}/save',
        {'id': 'f1', 'name': 'Invented Comics', 'url': 'http://catalog.example.test/opds', 'auth': kAuthNone});
    (await again).accept();
    await reply2;
    expect((await db.getFeedById('f1'))!.layout, kCatalogLayoutMixed);
  });

  test("a save waits for the TV: accepted, it's saved; a blank password keeps the stored one", () async {
    final change = server.changes.first;
    final reply = _post('/${server.code}/save', {
      'id': 'f1',
      'name': 'Renamed Comics',
      'url': 'http://catalog.example.test/opds',
      'auth': kAuthBasic,
      'username': 'reader2',
      'password': '',
      'verify': 'on',
    });
    final pending = await change;
    expect((await db.getFeedById('f1'))!.name, 'Invented <Comics>', reason: 'nothing saved yet');
    final save = pending.change as SetupSave;
    expect(save.draft.name, 'Renamed Comics');
    pending.accept();
    final (status, body) = await reply;
    expect(status, HttpStatus.ok);
    expect(body, contains('Saved'));
    final f = (await db.getFeedById('f1'))!;
    expect((f.name, f.username, f.password), ('Renamed Comics', 'reader2', _secret));
  });

  test('a new catalog, accepted; a rejected one is never saved', () async {
    var change = server.changes.first;
    var reply = _post('/${server.code}/save', {'name': 'Second Shelf', 'url': 'http://two.example.test/opds'});
    (await change).accept();
    await reply;
    final all = await db.watchAllFeeds().first;
    expect(all.map((f) => f.name), contains('Second Shelf'));

    change = server.changes.first;
    reply = _post('/${server.code}/save', {'name': 'Unwanted', 'url': 'http://three.example.test/opds'});
    (await change).reject();
    final (_, body) = await reply;
    expect(body, contains('declined in ComicCatcher'));
    expect((await db.watchAllFeeds().first).map((f) => f.name), isNot(contains('Unwanted')));
  });

  test('a delete waits for the TV too', () async {
    final change = server.changes.first;
    final reply = _post('/${server.code}/delete', {'id': 'f1'});
    final pending = await change;
    expect(pending.change, isA<SetupDelete>());
    expect(await db.getFeedById('f1'), isNotNull);
    pending.accept();
    await reply;
    expect(await db.getFeedById('f1'), isNull);
  });

  test('a catalog with no name or address goes nowhere near the TV', () async {
    var asked = false;
    final sub = server.changes.listen((_) => asked = true);
    final (_, body) = await _post('/${server.code}/save', {'name': ' ', 'url': 'http://x.example.test/'});
    expect(body, contains('needs a name'));
    expect(asked, isFalse);
    await sub.cancel();
  });

  test('stopping rejects a change still waiting, and stops listening', () async {
    final change = server.changes.first;
    final reply = _post('/${server.code}/save', {'name': 'Late', 'url': 'http://late.example.test/opds'});
    final pending = await change;
    final port = server.port;
    await server.stop();
    expect(await pending.decision, isFalse);
    await reply.catchError((_) => (0, ''));
    expect((await db.watchAllFeeds().first).map((f) => f.name), isNot(contains('Late')));
    await expectLater(Socket.connect(InternetAddress.loopbackIPv4, port!), throwsA(isA<SocketException>()));
    server = SetupServer(db: db, icons: _NoIcons()); // for tearDown
  });
}

/// A stand-in language for the pages.
class _OtherLanguage extends AppLocalizationsEn {
  _OtherLanguage() : super('fr');
  @override
  String get setupPageCatalogs => 'Catalogues';
  @override
  String get commonEdit => 'Modifier';
  @override
  String get setupPageAdd => 'Ajouter un catalogue';
  @override
  String get setupPageNeedsNameUrl => 'Il faut un nom et une adresse.';
}
