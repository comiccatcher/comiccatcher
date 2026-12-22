import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: size ?? 24.0,
      height: size ?? 24.0,
      colorFilter: tint != null ? ColorFilter.mode(tint, BlendMode.srcIn) : null,
    );
  }
}
