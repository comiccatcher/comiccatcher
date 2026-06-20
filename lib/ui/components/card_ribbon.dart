import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../style/ui_constants.dart';
import '../../data/providers.dart';
import 'comic_card.dart';

/// Custom ScrollBehavior to enable desktop mouse drag scrolling on horizontal ribbons
class MouseDragScrollBehavior extends MaterialScrollBehavior {
  const MouseDragScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
  };
}

class CardRibbon extends ConsumerStatefulWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  const CardRibbon({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  @override
  ConsumerState<CardRibbon> createState() => _CardRibbonState();
}

class _CardRibbonState extends ConsumerState<CardRibbon> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    double s(double val) => UIConstants.s(val);

    final size = settings.cardSize;
    final showLabels = settings.showLabels;
    final cardHeight = ComicCard.getCardHeight(size, showLabels);

    // Height of the ribbon wrapper. Add space for the scrollbar (~16px) + small padding
    final totalHeight = cardHeight + s(20.0);

    return SizedBox(
      height: totalHeight,
      child: ScrollConfiguration(
        behavior: const MouseDragScrollBehavior().copyWith(scrollbars: false),
        child: Scrollbar(
          controller: _scrollController,
          thumbVisibility: true,
          child: ListView.separated(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.fromLTRB(s(2.0), s(4.0), s(2.0), s(16.0)),
            itemCount: widget.itemCount,
            separatorBuilder: (context, index) => SizedBox(width: UIConstants.cardSpacing),
            itemBuilder: widget.itemBuilder,
          ),
        ),
      ),
    );
  }
}
