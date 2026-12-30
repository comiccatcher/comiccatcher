// The desktop's clip dialog: the preview, its size, and what Copy or
// Save did, said under it; all of it shows, even in a short window (a
// laptop's).

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:comiccatcher_flutter/data/platform/television.dart' show kDeviceChannel;
import 'package:comiccatcher_flutter/data/providers.dart' show kDefaultTheme;
import 'package:comiccatcher_flutter/l10n/l10n.dart';
import 'package:comiccatcher_flutter/ui/reader/clip_preview.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/l10n.dart';

/// A page-shaped clip (taller than wide), as a PNG.
Future<Uint8List> _pagePng() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 400, 600), Paint()..color = const Color(0xFF336699));
  final image = await recorder.endRecording().toImage(400, 600);
  return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

/// Opens the clip dialog in an 800 x [height] window; Copy's call answers
/// with [copy].
Future<void> _open(WidgetTester tester, double height, Future<Object?> Function() copy) async {
  tester.view.physicalSize = Size(800, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(kDeviceChannel, (call) => copy());
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(kDeviceChannel, null));
  final png = (await tester.runAsync(_pagePng))!;
  final colors = AppTheme.fromName(kDefaultTheme).colors;
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => shareClip(context, jpeg: png, name: 'a.jpg', size: const Size(400, 600), origin: Rect.zero, colors: colors),
        child: const Text('clip'),
      ),
    ),
  ));
  await tester.tap(find.text('clip'));
  await tester.pumpAndSettle();
  // The preview decoded (its real size).
  await tester.runAsync(() => precacheImage(MemoryImage(png), tester.element(find.byKey(const ValueKey('clip-preview-image')))));
  await tester.pumpAndSettle();
}

void main() {
  for (final height in [600.0, 400.0]) {
    testWidgets("Copy's message shows under the clip, in a short window too ($height high)", (tester) async {
      await _open(tester, height, () async => true);
      await tester.tap(find.byKey(const ValueKey('clip-copy')));
      await tester.pumpAndSettle();
      expect(find.text(en.readerClipCopied), findsOneWidget);
      final dialog = tester.getRect(find.byType(Dialog));
      final message = tester.getRect(find.byKey(const ValueKey('clip-done')));
      expect(message.bottom, lessThanOrEqualTo(dialog.bottom), reason: 'within the dialog, not cut off');
      expect(tester.takeException(), isNull, reason: 'nothing overflows');
    });
  }

  testWidgets('a Copy that fails with an error says it failed', (tester) async {
    await _open(tester, 900, () async => throw PlatformException(code: 'broken'));
    await tester.tap(find.byKey(const ValueKey('clip-copy')));
    await tester.pumpAndSettle();
    expect(find.text(en.readerClipCopyFailed), findsOneWidget);
  });
}
