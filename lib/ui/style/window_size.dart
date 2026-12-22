// Window size classes: the one place layouts decide by width (phone vs
// tablet vs wide window). This is separate from the interface mode
// (core/platform/app_mode.dart: policy and defaults) and from the input
// device (reader behaviour profiles): a narrow desktop window gets the
// compact layout, a landscape tablet the expanded one, whatever the mode.
//
// Material 3 window size classes. The widths are logical pixels and not
// scaled by UIConstants.s: they describe the screen, not our widgets.

import 'package:flutter/widgets.dart';

enum WindowSizeClass {
  /// Phones in portrait.
  compact,

  /// Small tablets, tablets in portrait, phones in landscape, narrow windows.
  medium,

  /// Tablets in landscape, desktops.
  expanded;

  /// Lower bounds of medium and expanded.
  static const double mediumMinWidth = 600;
  static const double expandedMinWidth = 840;

  static WindowSizeClass forWidth(double width) => width < mediumMinWidth
      ? compact
      : width < expandedMinWidth
          ? medium
          : expanded;

  /// The class of the whole window (MediaQuery size).
  static WindowSizeClass of(BuildContext context) => forWidth(MediaQuery.sizeOf(context).width);

  bool get isCompact => this == compact;
}
