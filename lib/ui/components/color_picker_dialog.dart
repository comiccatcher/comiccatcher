// A colour chooser: red, green and blue sliders, a hex field and a preview.
//
// port: Python's QColorDialog.getColor (the reader's Custom Color...),
// which Flutter has no counterpart for.

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../core/reader/page_background.dart';
import '../style/ui_constants.dart';

/// Preview swatch and dialog sizes.
const double _kSwatchHeight = 48;
const double _kDialogWidth = 320;
const double _kChannelLabelWidth = 16;
const double _kHexFieldWidth = 110;

/// Asks for a colour, starting from [initial]; null when cancelled.
Future<Rgb?> showColorPickerDialog(
  BuildContext context, {
  required Rgb initial,
  required Map<String, Color> colors,
  String? title,
}) =>
    showDialog<Rgb>(
      context: context,
      builder: (_) => ColorPickerDialog(initial: initial, colors: colors, title: title),
    );

class ColorPickerDialog extends StatefulWidget {
  final Rgb initial;
  final Map<String, Color> colors;
  /// The dialog's title (null: colorSelect, "Select Color").
  final String? title;

  const ColorPickerDialog({super.key, required this.initial, required this.colors, this.title});

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late Rgb _color = widget.initial;
  late final TextEditingController _hex = TextEditingController(text: hexColor(widget.initial));

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  /// A slider or the field changed the colour; the other follows.
  void _set(Rgb c, {bool fromHex = false}) {
    setState(() => _color = c);
    if (!fromHex) _hex.text = hexColor(c);
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final s = UIConstants.s;
    final fg = colors['content_primary']!;
    final text = TextStyle(color: fg);
    final tint = colors['brand_primary']!;
    Widget channel(String label, int value, Rgb Function(int) apply) => Row(children: [
          SizedBox(width: s(_kChannelLabelWidth), child: Text(label, style: text)),
          Expanded(
            child: Slider(
              key: ValueKey('channel-$label'),
              value: value.toDouble(),
              max: 255,
              divisions: 255,
              activeColor: tint,
              onChanged: (v) => _set(apply(v.round())),
            ),
          ),
          SizedBox(width: s(_kChannelLabelWidth * 2), child: Text('$value', style: text, textAlign: TextAlign.end)),
        ]);
    final c = _color;
    return AlertDialog(
      backgroundColor: colors['card_bg'],
      title: Text(widget.title ?? context.l10n.colorSelect, style: text),
      content: SizedBox(
        width: s(_kDialogWidth),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            key: const ValueKey('color-preview'),
            height: s(_kSwatchHeight),
            decoration: BoxDecoration(
              color: Color.fromARGB(255, c.r, c.g, c.b),
              border: Border.all(color: colors['layout_divider']!),
              borderRadius: BorderRadius.circular(s(4)),
            ),
          ),
          SizedBox(height: s(8)),
          channel('R', c.r, (v) => (r: v, g: c.g, b: c.b)),
          channel('G', c.g, (v) => (r: c.r, g: v, b: c.b)),
          channel('B', c.b, (v) => (r: c.r, g: c.g, b: v)),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: s(_kHexFieldWidth),
              child: TextField(
                key: const ValueKey('color-hex'),
                controller: _hex,
                style: text,
                decoration: InputDecoration(labelText: context.l10n.colorHex),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[#0-9a-fA-F]')), LengthLimitingTextInputFormatter(7)],
                onChanged: (v) {
                  final parsed = parseHexColor(v.toLowerCase());
                  if (parsed != null) _set(parsed, fromHex: true);
                },
              ),
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.commonCancel, style: text)),
        TextButton(onPressed: () => Navigator.pop(context, _color), child: Text(context.l10n.commonOk, style: text)),
      ],
    );
  }
}
