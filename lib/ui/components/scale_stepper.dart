// A percentage setting's - / + buttons with its value between them, and
// optionally a reset: the UI scale (Settings) and the card size (view
// options).

import 'package:flutter/material.dart';

import '../../core/platform/scale_range.dart';

class ScaleStepper extends StatelessWidget {
  final double value;
  final ScaleRange range;
  final ValueChanged<double> onChanged;
  final Map<String, Color> colors;

  /// Keys are '$keyPrefix-down', '-up' and '-reset'.
  final String keyPrefix;
  final String downTooltip;
  final String upTooltip;

  /// The reset button's text; no reset button when null.
  final String? resetLabel;

  /// The reset button centred under the - / + (narrower), not beside them.
  final bool resetBelow;

  const ScaleStepper({
    super.key,
    required this.value,
    required this.range,
    required this.onChanged,
    required this.colors,
    required this.keyPrefix,
    this.downTooltip = 'Smaller',
    this.upTooltip = 'Larger',
    this.resetLabel,
    this.resetBelow = false,
  });

  @override
  Widget build(BuildContext context) {
    final reset = resetLabel;
    final resetButton = reset == null
        ? null
        : TextButton(
            key: ValueKey('$keyPrefix-reset'),
            style: resetBelow
                ? TextButton.styleFrom(visualDensity: VisualDensity.compact, tapTargetSize: MaterialTapTargetSize.shrinkWrap)
                : null,
            onPressed: value == range.initial ? null : () => onChanged(range.initial),
            child: Text(reset),
          );
    final steps = Row(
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
        if (resetButton != null && !resetBelow) resetButton,
      ],
    );
    if (resetButton == null || !resetBelow) return steps;
    return Column(mainAxisSize: MainAxisSize.min, children: [steps, resetButton]);
  }
}
