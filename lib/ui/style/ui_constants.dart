import 'package:flutter/widgets.dart';

/// Fixed-width text (file paths, logs): the generic monospace family
/// (Android, Linux), else the platform's own (iOS and macOS: Menlo;
/// Windows: Consolas).
const String kMonoFontFamily = 'monospace';
const List<String> kMonoFontFallback = ['Menlo', 'Consolas', 'Courier New', 'Courier'];

/// [style] in the fixed-width font.
TextStyle monoText(TextStyle style) => style.copyWith(fontFamily: kMonoFontFamily, fontFamilyFallback: kMonoFontFallback);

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
  
  /// The cover box's height over its width (Python: 1.2). 1.5 is close to
  /// US comics (about 1.55) and trades; Stump offers 1.6, 1.5 and sqrt 2
  /// (manga, European albums). A card is its cover box plus its padding.
  static const double cardCoverAspect = 1.5;

  /// A card's cover height and width at [cardScale] (the card size
  /// setting; 1 is Python's medium).
  static double cardCoverHeightAt(double cardScale) => cardCoverHeight * cardScale;
  static double cardWidthAt(double cardScale) => cardCoverHeightAt(cardScale) / cardCoverAspect + 2 * cardPadding;

  static double get cardHeight => s(250.0);
  static double get cardSpacing => s(10.0);
  /// Extra room between a carousel's cards (a grid shares out its spare
  /// width; a carousel has none).
  static double get ribbonCardGap => s(6.0);
  static double get cardLabelHeight => s(55.0);

  static double get cardCoverHeight => s(180.0);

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

  /// Python LAYOUT_MARGIN_DEFAULT: bars' side margins and spacing.
  static double get layoutMarginDefault => s(10.0);
  
  static double get skeletonPadding => s(10.0);
  static double get skeletonRounding => s(3.0);
}
