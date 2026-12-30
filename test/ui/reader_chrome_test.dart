// The reader's top bar: Python's 38 px for a title alone; taller, with the
// subtitle on a second line, when there is one.

import 'package:comiccatcher_flutter/ui/reader/reader_chrome.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Size> _header(WidgetTester tester, String? subtitle) async {
  await tester.pumpWidget(MaterialApp(
    home: Align(
      alignment: Alignment.topCenter,
      child: ReaderHeader(
        metrics: ReaderChromeMetrics.desktop,
        colors: AppTheme.fromName('dark').colors,
        title: 'A Title',
        subtitle: subtitle,
        onBack: () {},
        menuButton: const SizedBox(width: 36, height: 36),
      ),
    ),
  ));
  return tester.getSize(find.byType(ReaderHeader));
}

void main() {
  testWidgets('title alone: Python bar height', (tester) async {
    final size = await _header(tester, null);
    expect(size.height, ReaderChromeMetrics.desktop.headerHeight);
    expect(find.byKey(const ValueKey('reader-subtitle')), findsNothing);
  });

  testWidgets('with a subtitle: a second line under the title, and a taller bar', (tester) async {
    final size = await _header(tester, 'The Subtitle');
    expect(size.height, greaterThan(ReaderChromeMetrics.desktop.headerHeight));
    final title = tester.getRect(find.byKey(const ValueKey('reader-title')));
    final sub = tester.getRect(find.byKey(const ValueKey('reader-subtitle')));
    expect(sub.top, greaterThanOrEqualTo(title.bottom));
    expect(sub.bottom, lessThanOrEqualTo(size.height));
    expect(tester.takeException(), isNull, reason: 'no overflow');
  });

  testWidgets('phone width: a smaller title and subtitle', (tester) async {
    double font(String key) => tester.widget<Text>(find.byKey(ValueKey(key))).style!.fontSize!;
    await _header(tester, 'The Subtitle');
    final wide = (font('reader-title'), font('reader-subtitle'));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _header(tester, 'The Subtitle');
    expect(font('reader-title'), kCompactReaderTitleFont);
    expect(font('reader-subtitle'), kCompactReaderSubtitleFont);
    expect(font('reader-title'), lessThan(wide.$1));
    expect(font('reader-subtitle'), lessThan(wide.$2));
  });
}
