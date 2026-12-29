// The desktop window's title: "ComicCatcher - <section>" while browsing
// (with what is open in it, e.g. "Catalogs - My Server"), and
// "ComicCatcher - <book>" while a book is open in the reader.
//
// New in v2 (Python's window is always titled "ComicCatcher").

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

const String kAppName = 'ComicCatcher';
const String kWindowTitleSeparator = ' - ';

/// The tabs, in order (their names: navSectionLabels, in the language).
const int kSectionCount = 3;
const int kLibrarySection = 0;
const int kCatalogsSection = 1;
const int kSettingsSection = 2;

bool _blank(String? s) => s == null || s.trim().isEmpty;

/// The title for [section] (the tab shown, followed by [sectionDetail],
/// what is open in it) or, when a book is open, [book].
String composeWindowTitle({String? section, String? sectionDetail, String? book}) {
  final where = _blank(sectionDetail) || _blank(section) ? section : '$section$kWindowTitleSeparator$sectionDetail';
  final detail = _blank(book) ? where : book;
  return _blank(detail) ? kAppName : '$kAppName$kWindowTitleSeparator$detail';
}

/// Keeps the window's title in step with what is shown. The shell reports
/// the section, a section's pages what is open in it (a catalog's name),
/// and the reader the book it opens and closes.
class WindowTitle {
  final void Function(String title) _apply;
  int? _section;
  String? _sectionName;
  final Map<int, String> _sectionDetails = {};
  String? _book;
  String? _shown;

  WindowTitle(this._apply);

  String get text => composeWindowTitle(section: _sectionName, sectionDetail: _sectionDetails[_section], book: _book);

  /// The tab shown ([section], kLibrarySection...), named [name].
  void setSection(int section, String name) {
    _section = section;
    _sectionName = name;
    _update();
  }

  /// What is open in [section] ([detail]); shown while that tab is.
  void setSectionDetail(int section, String detail) {
    _sectionDetails[section] = detail;
    _update();
  }

  /// Removes [section]'s detail if it is still [detail]: a page closing
  /// after the next one opened does not clear the newer name.
  void clearSectionDetail(int section, String detail) {
    if (_sectionDetails[section] != detail) return;
    _sectionDetails.remove(section);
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
