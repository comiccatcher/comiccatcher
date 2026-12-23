// Links open in the system's browser through url_launcher, on every
// platform (the About link and detail page links did nothing on phones).

import 'package:comiccatcher_flutter/ui/platform/open_link.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

class _FakeLauncher extends UrlLauncherPlatform with MockPlatformInterfaceMixin {
  final List<(String, PreferredLaunchMode)> opened = [];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add((url, options.mode));
    return true;
  }
}

void main() {
  test('opens the link outside the app', () async {
    final fake = _FakeLauncher();
    UrlLauncherPlatform.instance = fake;
    await openLink(kProjectHomeUrl);
    expect(fake.opened, [(kProjectHomeUrl, PreferredLaunchMode.externalApplication)]);
  });

  test('a link that is not a URL is ignored', () async {
    final fake = _FakeLauncher();
    UrlLauncherPlatform.instance = fake;
    await openLink('http://[bad');
    expect(fake.opened, isEmpty);
  });
}
