import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../style/theme_manager.dart';

/// Icons that differ by platform, drawn from getIconData rather than an
/// SVG: the back arrow is Apple's chevron on iOS and macOS, as Flutter's
/// own back buttons in the rest of the app draw it; the menu's dots run
/// across there, down elsewhere.
const Set<String> kPlatformIcons = {'back', 'menu'};

/// Flutter's own icon size, with nothing around to say otherwise.
const double kDefaultAppIconSize = 24;

class AppIcon extends StatelessWidget {
  final String name;
  final double? size;
  final Color? color;

  const AppIcon(this.name, {super.key, this.size, this.color});

  @override
  Widget build(BuildContext context) {
    // The SVGs are drawn in white: without a colour, take the surrounding
    // icon colour (the button's, the bar's, the theme's), as an Icon does.
    // Without a size, likewise the surrounding icon size (a rail's, a
    // bar's: at the UI scale).
    final icons = IconTheme.of(context);
    final tint = color ?? icons.color;
    final side = size ?? icons.size ?? kDefaultAppIconSize;
    if (kPlatformIcons.contains(name)) return Icon(getIconData(name), size: side, color: tint);
    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: side,
      height: side,
      colorFilter: tint != null ? ColorFilter.mode(tint, BlendMode.srcIn) : null,
    );
  }
}
