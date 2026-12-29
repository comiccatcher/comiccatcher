// The reader's settings, in a panel over the book: a sheet from the bottom
// on a phone, at the right on wider windows. The reader fills it, grouped
// by how often each is reached for (reading, appearance, page turning).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/app_icon.dart';
import '../style/ui_constants.dart';

/// The panel's width at the right of a wide window.
const double kReaderPanelWidth = 360;

/// The most of the screen's height the phone's sheet takes.
const double kReaderSheetHeightRatio = 0.7;

const double kReaderPanelRadius = 12;

/// Room around the panel's rows, and between its choices.
const double _kSide = 20;
const double _kRow = 8;
const double _kOptionIcon = 18;

/// A section's heading: larger than its settings, which are set in under
/// it.
const double _kSectionFont = 18;
const double _kIndent = 16;

/// How fast a setting's choices open and close.
const Duration kReaderChoiceOpen = Duration(milliseconds: 150);

/// The panel: a title with a close button over [children], which scroll.
/// Esc closes it; [firstFocus] (TV) gives its first control the focus as
/// it opens.
class ReaderSettingsPanel extends StatefulWidget {
  final Map<String, Color> colors;
  final String title;

  /// A sheet from the bottom (a phone), else a panel at the right.
  final bool sheet;
  final bool firstFocus;
  final VoidCallback onClose;
  final List<Widget> children;

  const ReaderSettingsPanel({
    super.key,
    required this.colors,
    required this.title,
    required this.sheet,
    required this.onClose,
    required this.children,
    this.firstFocus = false,
  });

  @override
  State<ReaderSettingsPanel> createState() => _ReaderSettingsPanelState();
}

class _ReaderSettingsPanelState extends State<ReaderSettingsPanel> {
  final FocusScopeNode _scope = FocusScopeNode(debugLabel: 'reader settings');

  @override
  void initState() {
    super.initState();
    if (widget.firstFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scope.focusedChild == null) _scope.nextFocus();
      });
    }
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final colors = widget.colors;
    final radius = Radius.circular(s(kReaderPanelRadius));
    return Material(
      color: colors['bg_header'],
      elevation: 8,
      clipBehavior: Clip.antiAlias,
      borderRadius: widget.sheet
          ? BorderRadius.only(topLeft: radius, topRight: radius)
          : BorderRadius.only(topLeft: radius, bottomLeft: radius),
      child: SafeArea(
        top: !widget.sheet,
        left: false,
        child: CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.escape): widget.onClose},
          child: FocusScope(
            node: _scope,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(s(_kSide), s(_kRow), s(_kRow), 0),
                  child: Row(children: [
                    Expanded(
                      child: Text(widget.title,
                          style: TextStyle(
                              color: colors['content_primary'],
                              fontSize: UIConstants.fontSizeSectionHeader,
                              fontWeight: FontWeight.bold)),
                    ),
                    // TV: Back closes it; the remote starts on a setting.
                    ExcludeFocus(
                      excluding: widget.firstFocus,
                      child: IconButton(
                        key: const ValueKey('reader-settings-close'),
                        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                        icon: Icon(Icons.close, color: colors['content_primary']),
                        onPressed: widget.onClose,
                      ),
                    ),
                  ]),
                ),
                // All built (not a lazy list): the remote can reach each.
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: s(_kSide)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.children),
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

/// A group of settings under a heading, a line above it.
class ReaderSettingsSection extends StatelessWidget {
  final Map<String, Color> colors;
  final String title;
  final List<Widget> children;
  const ReaderSettingsSection({super.key, required this.colors, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: s(_kSide), color: colors['layout_divider']),
        Padding(
          padding: EdgeInsets.fromLTRB(s(_kSide), s(_kRow), s(_kSide), s(_kRow)),
          child: Text(title,
              style: TextStyle(color: colors['content_primary'], fontSize: s(_kSectionFont), fontWeight: FontWeight.bold)),
        ),
        Padding(
          padding: EdgeInsets.only(left: s(_kIndent)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ],
    );
  }
}

/// Settings that belong to the one above them, set in under it.
class ReaderSettingsSub extends StatelessWidget {
  final List<Widget> children;
  const ReaderSettingsSub({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(left: UIConstants.s(_kIndent)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
}

/// One choice of a [ReaderSettingsChoice].
class ReaderOption {
  final String label;

  /// An [AppIcon] name, if it has one.
  final String? icon;
  final bool selected;
  final VoidCallback onSelected;
  const ReaderOption({required this.label, required this.selected, required this.onSelected, this.icon});
}

/// A setting with a few choices: one line, its name and the current
/// choice; a tap opens the choices under it, one to a line, the current
/// one checked, and a choice closes them.
class ReaderSettingsChoice extends StatefulWidget {
  final Map<String, Color> colors;
  final String label;
  final List<ReaderOption> options;

  /// Greyed out when it would change nothing now.
  final bool enabled;
  const ReaderSettingsChoice(
      {super.key, required this.colors, required this.label, required this.options, this.enabled = true});

  @override
  State<ReaderSettingsChoice> createState() => _ReaderSettingsChoiceState();
}

class _ReaderSettingsChoiceState extends State<ReaderSettingsChoice> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final colors = widget.colors;
    final fg = colors['content_primary']!;
    final current = widget.options.where((o) => o.selected).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: s(_kSide)),
          // The name, and the current choice as large, at the right: at
          // most half the line, cut short if longer.
          title: Row(children: [
            Expanded(child: Text(widget.label, style: TextStyle(color: fg))),
            if (current != null)
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(left: s(_kRow)),
                  child: Text(current.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(color: colors['content_secondary'])),
                ),
              ),
          ]),
          trailing: Icon(_open ? Icons.expand_less : Icons.expand_more, color: colors['content_secondary']),
          enabled: widget.enabled,
          onTap: () => setState(() => _open = !_open),
        ),
        AnimatedSize(
          duration: kReaderChoiceOpen,
          alignment: Alignment.topCenter,
          child: !_open || !widget.enabled
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: EdgeInsets.only(left: s(_kIndent)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final o in widget.options)
                        ListTile(
                          key: ValueKey('reader-option-${o.label}'),
                          dense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: s(_kSide)),
                          leading: o.icon == null ? null : AppIcon(o.icon!, size: s(_kOptionIcon), color: fg),
                          title: Text(o.label, style: TextStyle(color: fg)),
                          trailing: o.selected ? Icon(Icons.check, color: colors['brand_primary']) : null,
                          selected: o.selected,
                          onTap: () {
                            o.onSelected();
                            setState(() => _open = false);
                          },
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

/// A setting that is on or off.
class ReaderSettingsSwitch extends StatelessWidget {
  final Map<String, Color> colors;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// Greyed out when it would change nothing now.
  final bool enabled;
  const ReaderSettingsSwitch(
      {super.key,
      required this.colors,
      required this.label,
      required this.value,
      required this.onChanged,
      this.enabled = true});

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: UIConstants.s(_kSide)),
        title: Text(label, style: TextStyle(color: colors['content_primary'])),
        value: value,
        onChanged: enabled ? onChanged : null,
      );
}
