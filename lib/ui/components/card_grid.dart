// The one card grid rule, for the catalog browser and the library: as many
// columns of cards as fit inside the gutters, each card centred in an equal
// share of the width, rows the card's height.
//
// port: ui/views/scrolled_feed_view.py (columns from the card width and
//       GRID_GUTTER)

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../style/ui_constants.dart';
import 'book_card.dart';

/// Columns that fit [width] for cards of [metrics].
int cardColumns(double width, CardMetrics metrics) =>
    math.max(1, ((width - UIConstants.gridGutter * 2) / metrics.width).floor());

SliverGridDelegate cardGridDelegate(int columns, CardMetrics metrics) =>
    SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisExtent: metrics.height);

/// The gutters either side of a grid (and of a ribbon, lined up with it).
EdgeInsets get cardGridPadding => EdgeInsets.symmetric(horizontal: UIConstants.gridGutter);

/// A grid of [count] cards that scrolls with the page around it (a
/// section's grid).
class CardGrid extends StatelessWidget {
  final int count;
  final CardMetrics metrics;

  /// The card at a place in the grid.
  final Widget Function(int index) builder;

  const CardGrid({super.key, required this.count, required this.metrics, required this.builder});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: cardGridPadding,
          gridDelegate: cardGridDelegate(cardColumns(constraints.maxWidth, metrics), metrics),
          itemCount: count,
          itemBuilder: (context, i) => Center(child: builder(i)),
        ),
      );
}
