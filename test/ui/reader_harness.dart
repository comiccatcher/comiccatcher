// Shared set-up for reader viewport tests: fake pages and a phone-sized
// viewport with a harness recording what the reader reports.

import 'dart:convert';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/core/reader/reader_behavior.dart';
import 'package:comiccatcher_flutter/core/reader/spreads.dart';
import 'package:comiccatcher_flutter/data/reader/page_source.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_viewport.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The theme colours reader tests use.
final Map<String, Color> kTestColors = AppTheme.fromName('dark').colors;

/// A 1x1 PNG; the viewport lays pages out from PageImage's width/height.
final Uint8List kFakePng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');

class FakePages implements PageSource {
  final int count;
  FakePages(this.count);
  @override
  String get title => 'Fake';
  @override
  int get pageCount => count;
  // Each page has its own bytes (a copy), so pages are distinct images to
  // the image cache, as real pages are.
  final Map<int, PageImage> _pages = {};
  @override
  PageImage? peek(int index) => _pages.putIfAbsent(index, () => PageImage(Uint8List.fromList(kFakePng), 1000, 1500));
  @override
  Future<PageImage> page(int index, {bool prefetch = false}) async => peek(index)!;
  @override
  void prefetchAround(int index) {}
  @override
  Future<void> close() async {}
}

class Harness {
  int index;
  int chromeToggles = 0;
  int exits = 0;
  final List<bool> boundaries = [];
  Harness(this.index);
}

const kPhone = Size(400, 800);

/// Python's pull on touch (no slide), for the tests of that behaviour; it
/// is the mouse and trackpad behaviour.
final ReaderBehaviors kPullOnTouch = ReaderBehaviors.standard.copyWith(touch: kPythonBehavior);

Future<Harness> pumpReader(WidgetTester tester,
    {int start = 0,
    int pages = 5,
    bool rtl = false,
    ReaderBehaviors? behaviors,
    bool resetZoomOnTurn = false,
    bool showZoomLevel = false,
    PageLayout layout = PageLayout.single,
    bool sampleNeighbours = false,
    Widget Function(List<int> pages)? backgroundFor,
    bool tv = false,
    PageSource? source,
    Size screen = kPhone}) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = Harness(start);
  final src = source ?? FakePages(pages); // one source for the reader's life, as in the app
  await tester.pumpWidget(MaterialApp(
    home: StatefulBuilder(
      builder: (context, setState) => ReaderViewport(
        source: src,
        layout: layout,
        index: h.index,
        rtl: rtl,
        onIndexChanged: (i) => setState(() => h.index = i),
        onToggleChrome: () => h.chromeToggles++,
        onBoundary: h.boundaries.add,
        onExit: () => h.exits++,
        behaviors: behaviors,
        resetZoomOnTurn: resetZoomOnTurn,
        showZoomLevel: showZoomLevel,
        sampleNeighbours: sampleNeighbours,
        backgroundFor: backgroundFor,
        tv: tv,
        colors: kTestColors,
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return h;
}

ReaderViewportState readerState(WidgetTester t) => t.state<ReaderViewportState>(find.byType(ReaderViewport));

/// A single tap, waiting out the double-tap window.
Future<void> singleTap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

/// Zooms in on [at] as a double tap there would, even where a finger's
/// double tap does not zoom (the side zones).
Future<void> zoomAt(WidgetTester tester, Offset at) async {
  readerState(tester).controller.doubleTap(at, InputDevice.touch);
  await tester.pumpAndSettle();
}

Future<void> doubleTap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 80));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

