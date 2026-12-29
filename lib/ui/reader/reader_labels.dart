// The reader's choices in the user's language. The core's enums keep only
// their stored values; their names for people are here.

import '../../core/reader/page_background.dart';
import '../../core/reader/reader_behavior.dart';
import '../../core/reader/fit_zoom.dart' show FitMode;
import '../../core/reader/spreads.dart' show PageLayout;
import '../../l10n/l10n.dart';

/// Python _FIT_LABELS.
String fitLabel(AppLocalizations l, FitMode mode) => switch (mode) {
      FitMode.fitPage => l.readerFitPage,
      FitMode.fitWidth => l.readerFitWidth,
      FitMode.fitHeight => l.readerFitHeight,
      FitMode.original => l.readerFitOriginal,
      FitMode.custom => l.readerFitCustom,
    };

/// Python _LAYOUT_LABELS.
String layoutLabel(AppLocalizations l, PageLayout layout) => switch (layout) {
      PageLayout.single => l.readerLayoutSingle,
      PageLayout.spread => l.readerLayoutSpread,
      PageLayout.auto => l.readerLayoutAuto,
      PageLayout.continuous => l.readerContinuous,
    };

/// Python _BG_LABELS.
String backgroundLabel(AppLocalizations l, BackgroundMode mode) => switch (mode) {
      BackgroundMode.black => l.readerBgBlack,
      BackgroundMode.white => l.readerBgWhite,
      BackgroundMode.custom => l.readerBgCustom,
      BackgroundMode.median => l.readerBgMedian,
      BackgroundMode.vibrant => l.readerBgVibrant,
      BackgroundMode.contrast => l.readerBgContrast,
      BackgroundMode.smooth => l.readerBgSmooth,
      BackgroundMode.gradient => l.readerBgGradient,
      BackgroundMode.clean => l.readerBgClean,
      BackgroundMode.vibe => l.readerBgVibe,
      BackgroundMode.vibeGradient => l.readerBgVibeGradient,
      BackgroundMode.temporalVibe => l.readerBgTemporalVibe,
    };

/// Python's Page Quality menu.
String qualityLabel(AppLocalizations l, PageQuality q) => switch (q) {
      PageQuality.fast => l.readerQualityFast,
      PageQuality.smooth => l.readerQualitySmooth,
    };

String tapTurnLabel(AppLocalizations l, TapTurn t) => switch (t) {
      TapTurn.slide => l.readerTurnSlide,
      TapTurn.immediate => l.readerTurnImmediate,
      TapTurn.disabled => l.readerTurnDisabled,
    };

String swipeTurnLabel(AppLocalizations l, SwipeTurn t) => switch (t) {
      SwipeTurn.slide => l.readerTurnSlide,
      SwipeTurn.disabled => l.readerTurnDisabled,
    };
