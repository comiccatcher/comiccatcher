import 'package:flutter/widgets.dart';

class EscapeIntent extends Intent { const EscapeIntent(); }

/// Widths at or above this get the wide (rail, popover) layout; below it
/// the phone layout (bottom bar, bottom sheets).
const double kDesktopBreakpoint = 600.0;

class UIConstants {
  static double _scaleFactor = 1.0;

  static void setScaleFactor(double factor) {
    _scaleFactor = factor;
  }

  static double scale(double value) {
    return value * _scaleFactor;
  }

  // s() alias
  static double s(double value) => scale(value);

  // Central design tokens scaled
  static double get headerHeight => s(50.0);
  static double get statusHeight => s(2.0);
  
  static double get fontSizeSectionHeader => s(14.0);
  static double get fontSizeDefault => s(13.0);
  static double get fontSizeCardLabel => s(13.0);
  static double get fontSizeStatus => s(11.0);
  static double get fontSizeBottomBar => s(11.0);
  static double get fontSizeDebug => s(10.0);
  static double get fontSizeDetailTitle => s(24.0);
  static double get fontSizeDetailSubtitle => s(18.0);
  static double get fontSizeBadge => s(11.0);
  static double get fontSizePaging => s(14.0);
  static double get fontSizeDetailInfo => s(14.0);
  static double get fontSizeSearchTitle => s(28.0);
  static double get fontSizeSearchInput => s(16.0);
  static double get fontSizeBreadcrumb => s(13.0);
  static double get fontSizeSidebar => s(12.0);
  static double get fontSizeFeedList => s(14.0);
  static double get fontSizeFeedNameLarge => s(18.0);
  static double get fontSizeFeedUrlLarge => s(14.0);
  static double get feedIconSizeLarge => s(48.0);
  static double get fontSizeFeedNameSmall => s(16.0);
  static double get fontSizeFeedUrlSmall => s(12.0);
  static double get feedIconSizeSmall => s(32.0);

  static double get sidebarWidth => s(85.0);
  static double get navIconSize => s(32.0);
  static double get detailMetaWidth => s(100.0);
  
  static double get searchItemHeight => s(40.0);
  
  static double get readerBtnSize => s(36.0);
  static double get readerIconSize => s(20.0);
  static double get readerFontCounter => s(16.0);
  
  static double get cardWidth => s(150.0);
  static double get cardWidthSmall => s(110.0);
  static double get cardWidthMedium => s(150.0);
  static double get cardWidthLarge => s(210.0);

  static double get cardHeight => s(250.0);
  static double get cardSpacing => s(10.0);
  static double get cardLabelHeight => s(55.0);

  static double get cardCoverHeight => s(180.0);
  static double get cardCoverHeightSmall => s(132.0);
  static double get cardCoverHeightMedium => s(180.0);
  static double get cardCoverHeightLarge => s(252.0);

  static double get cardPadding => s(5.0);
  static double get cardMarginTop => s(2.0);
  static double get cardRounding => s(5.0);
  static double get cardBorderWidth => s(1.0);
  static double get cardBorderWidthSelected => s(2.0);
  
  static double get folderIconMargin => s(10.0);
  static double get folderBadgeSize => s(32.0);
  static double get folderBadgeOffsetY => s(4.0);
  
  static double get progressBarHeight => s(4.0);
  static double get progressBarTotalHeight => s(10.0);
  static double get progressBarMarginH => s(10.0);
  static double get progressBarOffsetY => s(6.0);
  static double get progressBarGap => s(2.0);
  
  static double get gridGutter => s(10.0);
  static double get ribbonLabelGap => s(25.0);
  static double get ribbonScrollbarGutter => s(10.0);
  static double get ribbonScrollbarHeight => s(6.0);
  static double get largeSectionThreshold => s(200.0);
  static double get viewportMargin => s(20.0);
  
  static double get skeletonPadding => s(10.0);
  static double get skeletonRounding => s(3.0);
}
