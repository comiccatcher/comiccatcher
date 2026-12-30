// Starting a book's download from a catalog, and saying so (the detail
// page's Download, the browser's quick details).
//
// port: views/feed_browser.py (_on_mini_detail_download ->
//       download_requested), views/feed_detail.py (the Download button)

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../data/providers.dart';

/// How long the "Started download" notice shows.
const Duration kDownloadNoticeDuration = Duration(seconds: 2);

void startBookDownload(
  BuildContext context,
  WidgetRef ref, {
  required String id,
  required String title,
  required String url,
  required Map<String, String> headers,
}) {
  ref.read(downloadManagerProvider).startDownload(id, title, url, headers);
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(content: Text(context.l10n.downloadStarted(title)), duration: kDownloadNoticeDuration),
  );
}
