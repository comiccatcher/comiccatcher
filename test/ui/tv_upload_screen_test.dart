// TV mode's Add Comics screen, with its server on the loopback address and
// a temporary library folder. Made-up file contents.

import 'dart:io';

import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/local/library_scanner.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/data/setup/page_certificate.dart';
import 'package:comiccatcher_flutter/data/setup/upload_server.dart';
import 'package:comiccatcher_flutter/l10n/app_localizations_en.dart';
import 'package:comiccatcher_flutter/ui/screens/tv_upload_screen.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Counts the scans asked for.
class _CountedScan extends ScanNotifier {
  int scans = 0;
  _CountedScan(AppDatabase db) : super(LibraryScanner(db: db, libraryDir: ''));

  @override
  Future<void> scan() async => scans++;
}

late Directory _library;
late _CountedScan _scan;

/// Made once for the file (making one takes a moment).
final PageCertificate _certificate = makePageCertificate();

Future<void> _pump(WidgetTester tester) async {
  // Widget tests answer every HttpClient request themselves (with an
  // error); these talk to the real server on the loopback address.
  final overrides = HttpOverrides.current;
  HttpOverrides.global = null;
  addTearDown(() => HttpOverrides.global = overrides);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  _library = (await tester.runAsync(() => Directory.systemTemp.createTemp('cc_upload_screen')))!;
  addTearDown(() => _library.deleteSync(recursive: true));
  _scan = _CountedScan(db);
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      libraryStoreProvider.overrideWithValue(libraryStoreFor(_library.path)),
      scanStateProvider.overrideWith((ref) => _scan),
      pageCertificateProvider.overrideWith((ref) => _certificate),
    ],
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => TvUploadScreen(host: () async => '127.0.0.1'))),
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

/// Lets the real sockets and files run.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// [reply]'s answer, running frames meanwhile (the server answers in
/// them).
Future<T> _reply<T>(WidgetTester tester, Future<T> reply) async {
  var done = false;
  reply.whenComplete(() => done = true).ignore();
  for (var i = 0; i < 200 && !done; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 20));
  }
  return (await tester.runAsync(() => reply))!;
}

String _address(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('setup-address'))).data!;

/// PUTs [bytes] as the file [name] to the page at [address]; its status.
Future<int> _put(String address, String name, List<int> bytes) async {
  final client = HttpClient();
  final req = await client.putUrl(Uri.parse('$address$kUploadPath?name=${Uri.encodeQueryComponent(name)}'));
  req.add(bytes);
  final res = await req.close();
  await res.drain<void>();
  client.close();
  return res.statusCode;
}

/// GETs the page at [address] over HTTPS, going on past the certificate
/// as a browser told to; its status.
Future<int> _getSecure(String address) async {
  final client = HttpClient()..badCertificateCallback = (_, _, _) => true;
  final res = await (await client.getUrl(Uri.parse(address))).close();
  await res.drain<void>();
  client.close();
  return res.statusCode;
}

void main() {
  testWidgets('the address and its QR code; a comic sent is listed, in the library, and scanned', (tester) async {
    await _pump(tester);
    final address = _address(tester);
    expect(address, matches(RegExp(r'^http://127\.0\.0\.1:\d+/[a-z0-9]+/$')));
    expect(tester.widget<QrImageView>(find.byType(QrImageView)), isNotNull);
    expect(find.byKey(const Key('upload-added')), findsNothing);

    late Future<int> put;
    await tester.runAsync(() async {
      put = _put(address, 'Lantern Bay #1.cbz', [1, 2, 3]);
    });
    final status = await _reply(tester, put);
    expect(status, HttpStatus.ok);
    await _settle(tester);
    expect(find.descendant(of: find.byKey(const Key('upload-added')), matching: find.text('Lantern Bay #1.cbz')), findsOneWidget);
    expect(File(p.join(_library.path, 'Lantern Bay #1.cbz')).existsSync(), isTrue);
    expect(_scan.scans, 1);
  });

  testWidgets('the HTTPS switch: the page served again over HTTPS, its address and note too; and back', (tester) async {
    await _pump(tester);
    final en = AppLocalizationsEn();
    final plain = _address(tester);
    expect(plain, startsWith('http://'));
    expect(find.text(en.tvPageUnencrypted), findsOneWidget);

    await tester.tap(find.byKey(const Key('page-https')));
    await _settle(tester);
    final secure = _address(tester);
    expect(secure, plain.replaceFirst('http://', 'https://'), reason: 'the same port and code');
    expect(find.text(en.tvPageEncrypted), findsOneWidget);
    late Future<int> status;
    await tester.runAsync(() async {
      status = _getSecure(secure);
    });
    expect(await _reply(tester, status), HttpStatus.ok);

    await tester.tap(find.byKey(const Key('page-https')));
    await _settle(tester);
    expect(_address(tester), plain);
    expect(find.text(en.tvPageUnencrypted), findsOneWidget);
  });

  testWidgets('leaving the screen stops the server', (tester) async {
    await _pump(tester);
    final address = _address(tester);
    Navigator.of(tester.element(find.byType(TvUploadScreen))).pop();
    await _settle(tester);
    late Future<bool> put;
    await tester.runAsync(() async {
      put = _put(address, 'Late.cbz', [1]).then((_) => false, onError: (Object _) => true);
    });
    final refused = await _reply(tester, put);
    expect(refused, isTrue);
    expect(_library.listSync(), isEmpty);
  });
}
