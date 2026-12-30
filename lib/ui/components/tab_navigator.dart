// A tab's own navigator (its pages stay open while another tab is shown),
// given the system back (Android's gesture or button) while its tab is the
// one on screen: back goes to the tab's page before, and leaves the app only
// from the tab's first page.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../screens/app_shell.dart' show navIndexProvider;

class TabNavigator extends ConsumerWidget {
  /// The tab's index in the shell (kLibrarySection...).
  final int section;
  final GlobalKey<NavigatorState> navigatorKey;

  /// The tab's first page.
  final WidgetBuilder first;

  const TabNavigator({super.key, required this.section, required this.navigatorKey, required this.first});

  @override
  Widget build(BuildContext context, WidgetRef ref) => NavigatorPopHandler(
        // The shell keeps every tab: only the one shown takes back. The
        // route tells every handler on it of a back another one stopped, so
        // the callback checks too.
        enabled: ref.watch(navIndexProvider) == section,
        onPopWithResult: (_) {
          if (ref.read(navIndexProvider) == section) navigatorKey.currentState?.maybePop();
        },
        child: Navigator(
          key: navigatorKey,
          onGenerateRoute: (_) => MaterialPageRoute(builder: first),
        ),
      );
}
