// Opens a web link in the system's browser, on every platform (Python
// QDesktopServices.openUrl / setOpenExternalLinks).

import 'package:url_launcher/url_launcher.dart';

/// The project's home page (Python settings.py GITHUB_PROJECT_URL).
const String kProjectHomeUrl = 'https://github.com/comiccatcher/comiccatcher';

Future<void> openLink(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
