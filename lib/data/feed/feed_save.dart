// Saving a catalog's settings: the catalog dialog's and the TV setup
// page's one way in. The settings are saved, then the catalog's icon is
// looked for again in the background.
//
// port: ui/views/feed_management.py (FeedEditDialog.save_feed,
//       _discover_and_save_icon)

import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../images/feed_icon_store.dart';
import '../local/database.dart';
import '../opds/opds_http.dart';
import 'feed_icon_discovery.dart';

/// A catalog's settings as entered. Blank text fields are null.
class FeedDraft {
  final String name;
  final String url;
  final String authType;
  final String? username;
  final String? password;
  final String? bearerToken;
  final String? apiKey;
  final Map<String, String> customHeaders;
  final bool verifySsl;
  final String pagingMode;
  final bool skipDetailView;

  /// kLabelFocusSent or kLabelFocusSeries.
  final String labelFocus;

  /// kCatalogLayoutCards, kCatalogLayoutMixed or kCatalogLayoutLists.
  final String layout;

  /// The kind of feed a connection test found (kFeedKindOpds2,
  /// kFeedKindOpds12); null when untested.
  final String? feedKind;

  FeedDraft({
    required String name,
    required String url,
    this.authType = kAuthNone,
    String? username,
    String? password,
    String? bearerToken,
    String? apiKey,
    this.customHeaders = const {},
    this.verifySsl = true,
    required this.pagingMode,
    this.skipDetailView = false,
    this.labelFocus = kLabelFocusSent,
    this.layout = kCatalogLayoutMixed,
    this.feedKind,
  })  : name = name.trim(),
        url = url.trim(),
        username = _field(username),
        password = _field(password),
        bearerToken = _field(bearerToken),
        apiKey = _field(apiKey);

  static String? _field(String? v) => v == null || v.trim().isEmpty ? null : v.trim();
}

/// A new catalog's id: the time it was made (as Python's).
String newFeedId() => DateTime.now().toUtc().millisecondsSinceEpoch.toString();

/// Saves [draft] as catalog [existing] (or a new one, [id] if given), then
/// looks for its icon in the background (its old icon kept until another
/// is found). Its kind of feed: the tested one, else the one it had while
/// its address is the same. Returns the catalog's id.
Future<String> saveFeed(AppDatabase db, FeedIconStore icons, FeedDraft draft, {Feed? existing, String? id}) async {
  id = existing?.id ?? id ?? newFeedId();
  await db.upsertFeed(FeedsCompanion(
    id: Value(id),
    name: Value(draft.name),
    url: Value(draft.url),
    authType: Value(draft.authType),
    username: Value(draft.username),
    password: Value(draft.password),
    bearerToken: Value(draft.bearerToken),
    apiKey: Value(draft.apiKey),
    customHeaders: Value(jsonEncode(draft.customHeaders)),
    iconUrl: Value(existing?.iconUrl),
    verifySsl: Value(draft.verifySsl),
    pagingMode: Value(draft.pagingMode),
    skipDetailView: Value(draft.skipDetailView),
    labelFocus: Value(draft.labelFocus),
    layout: Value(draft.layout),
    feedKind: Value(draft.feedKind ?? (existing?.url == draft.url ? existing?.feedKind : null)),
  ));
  final saved = await db.getFeedById(id);
  if (saved != null) {
    final dio = createOpdsDio(FeedAuth.fromFeed(saved));
    unawaited(discoverAndSaveFeedIcon(feed: saved, dio: dio, db: db, icons: icons).whenComplete(dio.close));
  }
  return id;
}
