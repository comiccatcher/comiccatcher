// The catalog list's sign of a catalog's kind of feed: the OPDS letters
// (from the OPDS Community's logo, without its books) on a squircle, the
// version under them, in the theme's quiet colours.

import 'package:material_ui/material_ui.dart';

import '../../data/local/database.dart' show kFeedKindOpds12, kFeedKindOpds2;
import '../../l10n/l10n.dart';

/// The OPDS letters, cut from https://opds.io/img/logo.png (its colours
/// deepened to read at a list row's size).
const String kOpdsLettersAsset = 'assets/opds/opds-letters.png';

/// The badge's side, before scaling.
const double kOpdsBadgeSize = 44.0;

/// The squircle's corner, and the letters' and version's room, as
/// fractions of its side.
const double _kCorner = 0.28;
const double _kSidePad = 0.1;
const double _kTopPad = 0.14;
const double _kBottomPad = 0.06;
const double _kVersionFont = 0.3;

/// The version a kind of feed shows under the letters.
const Map<String, String> _kVersions = {kFeedKindOpds2: '2.0', kFeedKindOpds12: '1.2'};

/// [kind]'s name (kFeedKindOpds2, kFeedKindOpds12), e.g. "OPDS 2.0
/// catalog"; null for an unknown kind.
String? feedKindName(AppLocalizations l, String? kind) => switch (kind) {
      kFeedKindOpds2 => l.catalogKindOpds2,
      kFeedKindOpds12 => l.catalogKindOpds12,
      _ => null,
    };

/// [kind]'s badge, [size] a side (smaller, whole, where there is less
/// room: a list row's trailing part is no taller than the row, short at
/// TV scale), its name on hover (or a long press). Nothing for an unknown
/// kind. In the theme's colours (a white tile glared in a dark one): a
/// card's fill and edge, the letters and version in the secondary text's.
class OpdsBadge extends StatelessWidget {
  final String? kind;
  final double size;
  final Map<String, Color> colors;

  const OpdsBadge({super.key, required this.kind, required this.size, required this.colors});

  @override
  Widget build(BuildContext context) {
    final ink = colors['content_secondary'];
    final version = _kVersions[kind];
    final name = feedKindName(context.l10n, kind);
    if (version == null || name == null) return const SizedBox.shrink();
    return Tooltip(
      message: name,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          width: size,
          height: size,
          decoration: ShapeDecoration(
            color: colors['bg_item_hover'],
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(size * _kCorner),
              side: BorderSide(color: colors['card_border'] ?? Colors.transparent),
            ),
          ),
          padding: EdgeInsets.fromLTRB(size * _kSidePad, size * _kTopPad, size * _kSidePad, size * _kBottomPad),
          child: Column(
            children: [
              Expanded(
                child: Image.asset(kOpdsLettersAsset,
                    fit: BoxFit.contain, filterQuality: FilterQuality.medium, color: ink, colorBlendMode: BlendMode.srcIn),
              ),
              Text(
                version,
                style: TextStyle(
                    fontSize: size * _kVersionFont, height: 1.0, fontWeight: FontWeight.bold, color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
