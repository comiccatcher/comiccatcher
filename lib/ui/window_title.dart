// The desktop window's title: "ComicCatcher - <section>" while browsing,
// "ComicCatcher - <book>" while a book is open in the reader.
//
// New in v2 (Python's window is always titled "ComicCatcher").

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

const String kAppName = 'ComicCatcher';
const String kWindowTitleSeparator = ' - ';

/// The title for [section] (the tab shown) or, when a book is open, [book].
String composeWindowTitle({String? section, String? book}) {
  final detail = (book != null && book.trim().isNotEmpty) ? book : section;
  return detail == null || detail.isEmpty ? kAppName : '$kAppName$kWindowTitleSeparator$detail';
}

/// Keeps the window's title in step with what is shown. The shell reports
/// the section, the reader the book it opens and closes.
class WindowTitle {
  final void Function(String title) _apply;
  String? _section;
  String? _book;
  String? _shown;

  WindowTitle(this._apply);

  String get text => composeWindowTitle(section: _section, book: _book);

  void setSection(String section) {
    _section = section;
    _update();
  }

  /// A book opened in the reader ([title]), or closed (null).
  void setBook(String? title) {
    _book = title;
    _update();
  }

  void _update() {
    final t = text;
    if (t == _shown) return;
    _shown = t;
    _apply(t);
  }
}

bool get _isDesktop => !kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS);

/// Only desktop windows have a title to set; elsewhere this does nothing.
final windowTitleProvider = Provider<WindowTitle>(
  (ref) => WindowTitle(_isDesktop ? (t) => windowManager.setTitle(t).catchError((_) {}) : (_) {}),
);
