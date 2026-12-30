// Settings > About > Open-Source Licences: Flutter's licence page. It lists
// every package's licence by itself; files bundled from elsewhere (the
// Feather and Lucide icons) are added here.

import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../l10n/l10n.dart';
import 'components/book_card.dart' show kAppIconAsset;
import 'keys/view_help.dart';

/// The icons' licences (Feather: MIT; Lucide: ISC), bundled with them.
const String kIconLicensesAsset = 'assets/icons/LICENSES.txt';

/// The icon sets, as the licence page lists them.
const List<String> kIconLicensePackages = ['Feather icons', 'Lucide icons'];

/// Adds the bundled files' licences to the page (once, at start).
void registerBundledLicenses() => LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(kIconLicensePackages, await rootBundle.loadString(kIconLicensesAsset));
    });

/// The app icon's size on the page (before UI scaling).
const double kLicensesIconSize = 48;

/// The licence page, headed by the app's name, [version] (its build) and
/// icon. Esc (the remote's Back) steps back as the system's Back does:
/// from a package's licence to the list, then out.
void showLicenses(BuildContext context, {required String version, required double iconSize}) {
  final title = context.l10n.settingsLicenses;
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (page) => ViewHelp(
      title: title,
      onBack: () => Navigator.of(page).maybePop(),
      child: LicensePage(
        applicationName: 'ComicCatcher',
        applicationVersion: version,
        applicationIcon: Image.asset(kAppIconAsset, width: iconSize, height: iconSize),
      ),
    ),
  ));
}
