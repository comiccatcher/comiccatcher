import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../style/theme_manager.dart';

/// Icons that differ by platform, drawn from getIconData rather than an
/// SVG: the back arrow is Apple's chevron on iOS and macOS, as Flutter's
/// own back buttons in the rest of the app draw it.
const Set<String> kPlatformIcons = {'back'};

class AppIcon extends StatelessWidget {
  final String name;
  final double? size;
  final Color? color;

  const AppIcon(this.name, {super.key, this.size, this.color});

  @override
  Widget build(BuildContext context) {
    // The SVGs are drawn in white: without a colour, take the surrounding
    // icon colour (the button's, the bar's, the theme's), as an Icon does.
    final tint = color ?? IconTheme.of(context).color;
    if (kPlatformIcons.contains(name)) return Icon(getIconData(name), size: size ?? 24.0, color: tint);
    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: size ?? 24.0,
      height: size ?? 24.0,
      colorFilter: tint != null ? ColorFilter.mode(tint, BlendMode.srcIn) : null,
    );
  }
}
