// The top bars' sizes. In the compact (phone) layout they are smaller:
// the titles are mostly cut short there anyway, and every line of height
// counts. Wider layouts keep Flutter's AppBar defaults (desktop parity),
// at the UI scale (TV mode's is large: at 1, the defaults themselves).

import 'package:material_ui/material_ui.dart';

import '../components/app_icon.dart' show kDefaultAppIconSize;
import 'ui_constants.dart';
import 'window_size.dart';

/// A view's title in its top bar (Catalogs, Library, Downloads, Settings).
const double kHeaderTitleSize = 20;

/// Compact layout: the title; the bar's height; the leading (back) slot's
/// width; the gap either side of the title; the bar's icons.
const double kCompactHeaderTitleSize = 16;
const double kCompactHeaderHeight = 48;
const double kCompactHeaderLeadingWidth = 48; // a full touch target
const double kCompactHeaderTitleSpacing = 12;
const double kCompactHeaderIconSize = 20;

bool _compact(BuildContext context) => WindowSizeClass.of(context).isCompact;

/// The title size for a top bar's own title text.
double headerTitleSize(BuildContext context) =>
    UIConstants.s(_compact(context) ? kCompactHeaderTitleSize : kHeaderTitleSize);

/// A top bar's detail after its title (the library's view), this much of
/// the title's size.
const double kHeaderDetailRatio = 0.75;

/// The size for a detail after a top bar's title.
double headerDetailSize(BuildContext context) => headerTitleSize(context) * kHeaderDetailRatio;

/// The size for an icon in a top bar.
double headerIconSize(BuildContext context, double regular) =>
    UIConstants.s(_compact(context) ? kCompactHeaderIconSize : regular);

/// Gives the app's top bars their compact sizes in the compact layout
/// (above the navigator, so every view's AppBar takes them).
class HeaderTheme extends StatelessWidget {
  final Widget child;
  const HeaderTheme({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final theme = Theme.of(context);
    final bar = theme.appBarTheme;
    if (!_compact(context)) {
      final icons = IconThemeData(size: s(kDefaultAppIconSize), color: bar.foregroundColor);
      return Theme(
        data: theme.copyWith(
          appBarTheme: bar.copyWith(toolbarHeight: s(kToolbarHeight), iconTheme: icons, actionsIconTheme: icons),
        ),
        child: child,
      );
    }
    final icons = IconThemeData(size: s(kCompactHeaderIconSize), color: bar.foregroundColor);
    return Theme(
      data: theme.copyWith(
        appBarTheme: bar.copyWith(
          toolbarHeight: s(kCompactHeaderHeight),
          leadingWidth: s(kCompactHeaderLeadingWidth),
          titleSpacing: s(kCompactHeaderTitleSpacing),
          iconTheme: icons,
          actionsIconTheme: icons,
          titleTextStyle: (theme.textTheme.titleLarge ?? const TextStyle())
              .copyWith(fontSize: s(kCompactHeaderTitleSize), color: bar.foregroundColor),
        ),
      ),
      child: child,
    );
  }
}
