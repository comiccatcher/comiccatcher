// The browsers' card size: one percentage of the base card (covers
// UIConstants.cardCoverHeight tall), stepped like the UI scale. Not
// Python's, which has three sizes (S, M, L); a saved size carries over as
// the nearest percentage.

import 'scale_range.dart';

const ScaleRange kCardScaleRange = ScaleRange(min: 0.6, max: 2.0, step: 0.1, initial: 1.0);

/// The detail page's carousels: Python's small cards.
const double kDetailCardScale = 0.75;

/// The old three sizes (the card_size setting) as percentages.
const Map<String, double> kLegacyCardSizeScales = {'small': 0.7, 'medium': 1.0, 'large': 1.4};

/// The card scale from the saved [scale], else the old saved [size], else
/// the default.
double cardScaleFrom(double? scale, String? size) =>
    kCardScaleRange.clamp(scale ?? kLegacyCardSizeScales[size]);
