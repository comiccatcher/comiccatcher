// A percentage setting's - / + buttons with its value between them: the
// UI scale (Settings) and the card size (view options).

import 'package:material_ui/material_ui.dart';

import '../../core/platform/scale_range.dart';

class ScaleStepper extends StatelessWidget {
  final double value;
  final ScaleRange range;
  final ValueChanged<double> onChanged;
  final Map<String, Color> colors;

  /// Keys are '$keyPrefix-down' and '-up'.
  final String keyPrefix;
  final String downTooltip;
  final String upTooltip;

  const ScaleStepper({
    super.key,
    required this.value,
    required this.range,
    required this.onChanged,
    required this.colors,
    required this.keyPrefix,
    this.downTooltip = 'Smaller',
    this.upTooltip = 'Larger',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: ValueKey('$keyPrefix-down'),
          tooltip: downTooltip,
          icon: Icon(Icons.remove, color: colors['content_primary']),
          onPressed: value <= range.min ? null : () => onChanged(range.stepped(value, -1)),
        ),
        Text(scalePercentLabel(value), style: TextStyle(color: colors['content_primary'])),
        IconButton(
          key: ValueKey('$keyPrefix-up'),
          tooltip: upTooltip,
          icon: Icon(Icons.add, color: colors['content_primary']),
          onPressed: value >= range.max ? null : () => onChanged(range.stepped(value, 1)),
        ),
      ],
    );
  }
}
