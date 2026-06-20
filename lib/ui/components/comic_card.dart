import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../../data/providers.dart';

class ComicCard extends ConsumerStatefulWidget {
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final Map<String, String>? headers;
  final File? localCoverFile;
  final bool isFolder;
  final double progress; // 0.0 to 1.0
  final bool isDimmed;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final IconData? folderBadgeIcon;
  final String? folderBadgeImageUrl;

  const ComicCard({
    super.key,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.headers,
    this.localCoverFile,
    this.isFolder = false,
    this.progress = 0.0,
    this.isDimmed = false,
    required this.onTap,
    this.onLongPress,
    this.folderBadgeIcon,
    this.folderBadgeImageUrl,
  });

  static double getCardWidth(String size) {
    switch (size) {
      case 'small':
        return UIConstants.cardWidthSmall;
      case 'large':
        return UIConstants.cardWidthLarge;
      case 'medium':
      default:
        return UIConstants.cardWidthMedium;
    }
  }

  static double getCardCoverHeight(String size) {
    switch (size) {
      case 'small':
        return UIConstants.cardCoverHeightSmall;
      case 'large':
        return UIConstants.cardCoverHeightLarge;
      case 'medium':
      default:
        return UIConstants.cardCoverHeightMedium;
    }
  }

  static double getCardHeight(String size, bool showLabels) {
    final coverH = getCardCoverHeight(size);
    if (showLabels) {
      return coverH + UIConstants.cardLabelHeight;
    }
    return coverH;
  }

  @override
  ConsumerState<ComicCard> createState() => _ComicCardState();
}

class _ComicCardState extends ConsumerState<ComicCard> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    final settings = ref.watch(settingsProvider);
    double s(double val) => UIConstants.s(val);

    final size = settings.cardSize;
    final showLabels = settings.showLabels;

    final width = ComicCard.getCardWidth(size);
    final coverHeight = ComicCard.getCardCoverHeight(size);
    final height = ComicCard.getCardHeight(size, showLabels);

    final double coverOpacity = (widget.isDimmed || widget.progress >= 1.0) ? 0.5 : 1.0;

    Widget coverChild;
    if (widget.isFolder) {
      final folderSize = width * 0.4;
      coverChild = Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              getIconData('folder'),
              size: folderSize,
              color: colors['brand_primary'],
            ),
            if (widget.folderBadgeIcon != null)
              Positioned(
                bottom: folderSize * 0.05,
                child: Icon(
                  widget.folderBadgeIcon,
                  size: folderSize * 0.35,
                  color: colors['content_primary'],
                ),
              ),
            if (widget.folderBadgeImageUrl != null && widget.folderBadgeImageUrl!.isNotEmpty)
              Positioned(
                bottom: folderSize * 0.05,
                child: Container(
                  width: folderSize * 0.35,
                  height: folderSize * 0.35,
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                  ),
                  child: Image.network(
                    widget.folderBadgeImageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                  ),
                ),
              ),
          ],
        ),
      );
    } else if (widget.localCoverFile != null && widget.localCoverFile!.existsSync()) {
      coverChild = Opacity(
        opacity: coverOpacity,
        child: Image.file(
          widget.localCoverFile!,
          fit: BoxFit.contain,
          width: width,
          height: coverHeight,
        ),
      );
    } else if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty) {
      coverChild = Opacity(
        opacity: coverOpacity,
        child: Image.network(
          widget.imageUrl!,
          headers: widget.headers,
          fit: BoxFit.contain,
          width: width,
          height: coverHeight,
          errorBuilder: (context, error, stackTrace) => Center(
            child: Icon(
              getIconData('book'),
              size: width * 0.3,
              color: colors['content_secondary'],
            ),
          ),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(child: CircularProgressIndicator());
          },
        ),
      );
    } else {
      coverChild = Center(
        child: Icon(
          getIconData('book'),
          size: width * 0.3,
          color: colors['content_secondary'],
        ),
      );
    }

    final borderCol = _isFocused 
        ? colors['brand_primary']! 
        : colors['card_border']!;
    final borderWidth = _isFocused 
        ? UIConstants.cardBorderWidthSelected + s(1.0) 
        : UIConstants.cardBorderWidth;

    return Focus(
      onFocusChange: (focused) {
        setState(() {
          _isFocused = focused;
        });
        if (focused) {
          Scrollable.ensureVisible(
            context,
            alignment: 0.5,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
          );
        }
      },
      child: Container(
        width: width,
        height: height,
        margin: EdgeInsets.symmetric(vertical: s(2.0)),
        child: Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.cardRounding),
            side: BorderSide(color: borderCol, width: borderWidth),
          ),
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cover Area
                Container(
                  height: coverHeight,
                  color: colors['bg_item_hover'],
                  child: Stack(
                    children: [
                      Positioned.fill(child: coverChild),
                      // Dimming read overlay
                      if (widget.isDimmed || widget.progress >= 1.0)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black.withOpacity(0.3),
                          ),
                        ),
                      // Progress bar overlay (Netflix-style)
                      if (widget.progress > 0.0 && widget.progress <= 1.0)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: s(4.0),
                            color: colors['bg_item_hover']?.withOpacity(0.8),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: widget.progress.clamp(0.0, 1.0),
                              child: Container(
                                color: widget.progress >= 1.0
                                    ? colors['status_success']
                                    : colors['brand_primary'],
                              ),
                            ),
                          ),
                        ),
                      // Read check badge
                      if (widget.progress >= 1.0)
                        Positioned(
                          top: s(6.0),
                          right: s(6.0),
                          child: Container(
                            padding: EdgeInsets.all(s(2.0)),
                            decoration: BoxDecoration(
                              color: colors['status_success']?.withOpacity(0.9),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              getIconData('check'),
                              size: s(12.0),
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // Label Area
                if (showLabels)
                  Expanded(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: s(6.0), vertical: s(4.0)),
                      color: colors['bg_header'],
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: UIConstants.fontSizeCardLabel,
                              fontWeight: FontWeight.bold,
                              color: colors['content_primary'],
                            ),
                          ),
                          if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                            SizedBox(height: s(2.0)),
                            Text(
                              widget.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: s(11.0),
                                color: colors['content_secondary'],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
