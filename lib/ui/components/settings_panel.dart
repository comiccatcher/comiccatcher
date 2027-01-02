// A settings panel (the reader's, a catalog's view options): a list of
// groups, each line with its icon; a choice opens its own page in the
// panel (its options, then the settings that belong to it), and Back
// returns to the list. The screen describes its settings; the panel lays
// them out, framed itself (the reader's, over the book: a sheet from the
// bottom on a phone, at the right on wider windows) or in a sheet or
// popover that frames and scrolls it.

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_icon.dart';
import '../style/theme_manager.dart' show getIconData;
import '../style/ui_constants.dart';

/// The panel's width at the right of a wide window.
const double kSettingsPanelWidth = 460;

/// The most of the screen's height the phone's sheet takes.
const double kSettingsSheetHeightRatio = 0.7;

const double kSettingsPanelRadius = 12;

/// How fast a choice's page slides in and out.
const Duration kSettingsPageSlide = Duration(milliseconds: 180);

/// The phone's sheet closes when let go past this share of its height, or
/// flung down faster than [_kSheetFlingVelocity] (as Flutter's sheets).
const double _kSheetCloseRatio = 0.25;
const double _kSheetFlingVelocity = 700;

/// The drag handle, as Flutter's sheets draw it (Material 3).
const Size _kDragHandleSize = Size(32, 4);

/// Room around the groups, and their cards' corners.
const double _kSide = 16;
const double _kGap = 8;
/// A settings card's corners (navigation lists share them).
const double kSettingsCardRadius = 10;
const double _kIcon = 22;

/// Type sizes, as Plezy's sheets: the title, and everything else (group
/// headings, lines, choices) at one size.
const double _kTitleFont = 18;
const double _kFont = 14;

/// A choice's note, under its name.
const double _kNoteFont = 12;

/// A greyed-out line's opacity: all of it (the theme's colours on its text
/// would otherwise keep it bright).
const double _kDisabledAlpha = 0.4;

/// One choice of a [ChoiceSetting].
class SettingOption {
  final String label;

  /// An [AppIcon] name, if it has one.
  final String? icon;

  /// Shown in grey at its right (a facet's count), if any.
  final String? detail;

  /// Shown in grey under its name (what it does), if any.
  final String? note;
  final bool selected;
  final VoidCallback onSelected;
  const SettingOption(
      {required this.label, required this.selected, required this.onSelected, this.icon, this.detail, this.note});
}

sealed class Setting {
  /// An [AppIcon] name; none for what the app didn't name (a server's
  /// facets).
  final String? icon;
  final String label;

  /// Greyed out when it would change nothing now.
  final bool enabled;
  const Setting({required this.label, this.icon, this.enabled = true});
}

/// A line that opens its own page: its name, what it is now, a chevron.
sealed class PagedSetting extends Setting {
  /// Names its page.
  final String id;
  const PagedSetting({required this.id, required super.label, super.icon, super.enabled});

  /// Shown at the line's right.
  String? get current;
}

/// A setting with a few choices: a line with its current choice; its own
/// page lists them, then [more] (the settings that belong to it). On a
/// page it shows as its options under its name.
class ChoiceSetting extends PagedSetting {
  final List<SettingOption> options;

  final List<Setting> more;
  const ChoiceSetting({
    required super.id,
    required super.label,
    super.icon,
    required this.options,
    this.more = const [],
    super.enabled,
  });

  @override
  String? get current => options.where((o) => o.selected).firstOrNull?.label;
}

/// A line opening a page of more settings (Debug, About); [detail] at its
/// right (a version).
class PageSetting extends PagedSetting {
  final String? detail;
  final List<Setting> settings;
  const PageSetting({required super.id, required super.label, required this.settings, super.icon, this.detail});

  @override
  String? get current => detail;
}

/// A setting with its own control at the line's right (a stepper).
class ControlSetting extends Setting {
  final Widget control;
  const ControlSetting({required super.label, required this.control, super.icon, super.enabled});
}

/// A setting that is on or off; its icon in the accent colour when on.
class SwitchSetting extends Setting {
  /// Its key's name ('setting-<id>'), if it has one.
  final String? id;
  final bool value;
  final ValueChanged<bool> onChanged;
  const SwitchSetting(
      {required super.label, required this.value, required this.onChanged, super.icon, this.id, super.enabled});
}

/// Something to do (clear a cache), or another screen to open ([opens]:
/// a chevron); [danger]: in the danger colour.
class ActionSetting extends Setting {
  /// Its key's name ('setting-<id>'), if it has one.
  final String? id;
  final VoidCallback onTap;
  final bool opens;
  final bool danger;
  const ActionSetting(
      {required super.label,
      required this.onTap,
      super.icon,
      this.id,
      this.opens = false,
      this.danger = false,
      super.enabled});
}

/// Anything else on a card (a folder field, the About block): under its
/// icon and name when [titled]; [indented]: in line with the name, not
/// the icon (lines that belong to it).
class CustomSetting extends Setting {
  final Widget child;
  final bool titled;
  final bool indented;
  const CustomSetting(
      {required super.label, required this.child, super.icon, this.titled = true, this.indented = false});
}

class SettingsGroup {
  final String title;
  final List<Setting> settings;
  const SettingsGroup(this.title, this.settings);
}

/// The panel: the groups, or the open choice's page ([page], a choice's
/// id). Esc goes back from a page, else closes. [tv]: the remote starts on
/// the first line, on a page on its current choice, and back on the line
/// it came from.
class SettingsPanel extends StatefulWidget {
  final Map<String, Color> colors;

  /// Over the list; none: no header there (a screen's own bar names it).
  final String? title;

  /// The title's icon on the list; none: no icon.
  final String? icon;
  final List<SettingsGroup> groups;
  final String? page;

  /// A page has a back arrow to the list; false: the panel is that page
  /// alone (Esc and Back still call [onBack]).
  final bool canGoBack;

  /// Framed itself as a sheet from the bottom (a phone), else as a panel
  /// at the right; null: in a sheet or popover, which frames and scrolls
  /// it.
  final bool? sheet;
  final bool tv;
  final ValueChanged<String> onOpen;
  final VoidCallback onBack;

  /// None: no close button (a screen, left by its own means).
  final VoidCallback? onClose;

  const SettingsPanel({
    super.key,
    required this.colors,
    required this.title,
    required this.groups,
    required this.page,
    required this.sheet,
    required this.onOpen,
    required this.onBack,
    this.onClose,
    this.icon = 'sliders',
    this.canGoBack = true,
    this.tv = false,
  });

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  /// The phone's sheet dragged down this far; [_dragging] while a finger
  /// is on it (no spring back).
  double _drag = 0;
  bool _dragging = false;

  /// The page last left: back on the list, the remote is on its line.
  String? _cameFrom;

  /// Each choice's option the remote starts on (its place): the one chosen
  /// as its page opened, kept while it is open. Moved to a new pick, its
  /// focus node would leave the row the remote is on, the focus falling
  /// back to the row before (left highlighted, the pick not).
  final Map<String, int> _startOption = {};

  /// TV: where the remote goes on the list and on each page (its own node:
  /// while one slides out, it still holds the focus, so the next is moved
  /// there once built rather than autofocused).
  final Map<String?, FocusNode> _targets = {};

  FocusNode _target(String? page) => _targets[page] ??= FocusNode(debugLabel: 'settings ${page ?? 'list'}');

  @override
  void initState() {
    super.initState();
    _focusTarget();
  }

  @override
  void didUpdateWidget(SettingsPanel old) {
    super.didUpdateWidget(old);
    if (old.page != null && widget.page == null) _cameFrom = old.page;
    if (old.page != widget.page) {
      _startOption.clear();
      _focusTarget();
    }
  }

  void _focusTarget() {
    if (!widget.tv) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _target(widget.page)..requestFocus();
      // Back on the list, its line may be off the screen (the list
      // scrolled as the page was): shown, whichever side it is on.
      if (target.context case final line?) {
        Scrollable.ensureVisible(line, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
        Scrollable.ensureVisible(line, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
      }
    });
  }

  @override
  void dispose() {
    for (final node in _targets.values) {
      node.dispose();
    }
    super.dispose();
  }

  PagedSetting? get _open => widget.page == null
      ? null
      : widget.groups
          .expand((g) => g.settings)
          .whereType<PagedSetting>()
          .where((c) => c.id == widget.page)
          .firstOrNull;

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final colors = widget.colors;
    final fg = colors['content_primary'];
    final radius = Radius.circular(s(kSettingsPanelRadius));
    final open = _open;
    final sheet = widget.sheet;
    final framed = sheet != null;
    // All built (not a lazy list): the remote can reach each.
    final content = Column(
      key: ValueKey(open?.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: open == null ? _list() : _page(open),
    );
    final pages = AnimatedSwitcher(
      duration: kSettingsPageSlide,
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
      child: framed
          ? SingleChildScrollView(
              key: ValueKey(open?.id),
              padding: EdgeInsets.fromLTRB(s(_kSide), 0, s(_kSide), s(_kSide)),
              child: content,
            )
          : Padding(
              key: ValueKey(open?.id),
              padding: EdgeInsets.fromLTRB(s(_kSide), 0, s(_kSide), s(_kSide)),
              child: content,
            ),
    );
    final escape = open != null ? widget.onBack : widget.onClose;
    final title = open?.label ?? widget.title;
    final panel = CallbackShortcuts(
          bindings: {if (escape != null) const SingleActivator(LogicalKeyboardKey.escape): escape},
          child: FocusScope(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(open == null || !widget.canGoBack ? s(_kSide) : 0, s(4), s(4), 0),
                  child: Row(children: [
                    // The list: the settings' icon; a page: back, and the
                    // setting's icon. TV: Back goes back and closes; the
                    // remote stays on the settings.
                    if (open == null) ...[
                      if (widget.icon case final icon?)
                        Padding(
                          padding: EdgeInsets.only(right: s(_kGap * 1.5)),
                          child: AppIcon(icon, size: s(_kIcon), color: fg),
                        ),
                    ] else ...[
                      if (widget.canGoBack)
                        ExcludeFocus(
                          excluding: widget.tv,
                          child: IconButton(
                            key: const ValueKey('settings-back'),
                            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                            icon: Icon(getIconData('back'), color: fg), // the platform's (iOS: the chevron)
                            onPressed: widget.onBack,
                          ),
                        ),
                      if (_icon(open.icon, accent: false) case final icon?)
                        Padding(padding: EdgeInsets.only(right: s(_kGap * 1.5)), child: icon),
                    ],
                    Expanded(
                      child: Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: fg, fontSize: s(_kTitleFont), fontWeight: FontWeight.bold)),
                    ),
                    if (widget.onClose case final close?)
                      ExcludeFocus(
                        excluding: widget.tv,
                        child: IconButton(
                          key: const ValueKey('settings-close'),
                          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                          icon: Icon(Icons.close, color: fg),
                          onPressed: close,
                        ),
                      ),
                  ]),
                ),
                framed ? Flexible(child: pages) : pages,
              ],
            ),
          ),
        );
    if (!framed) return panel;
    final frame = Material(
      color: colors['bg_header'],
      elevation: 8,
      clipBehavior: Clip.antiAlias,
      borderRadius: sheet
          ? BorderRadius.only(topLeft: radius, topRight: radius)
          : BorderRadius.only(topLeft: radius, bottomLeft: radius),
      child: SafeArea(top: !sheet, left: false, child: sheet ? _withHandle(panel) : panel),
    );
    if (!sheet) return frame;
    // Dragged down, it follows; let go far or fast enough, it closes,
    // else springs back. In the list, the list scrolls instead (when it
    // has more than fits), as in Flutter's sheets.
    return GestureDetector(
      onVerticalDragUpdate: (d) => setState(() {
        _dragging = true;
        _drag = (_drag + d.delta.dy).clamp(0, double.infinity);
      }),
      onVerticalDragEnd: (d) {
        final height = context.size?.height ?? 0;
        final close = _drag > height * _kSheetCloseRatio || (d.primaryVelocity ?? 0) > _kSheetFlingVelocity;
        setState(() {
          _dragging = false;
          _drag = 0;
        });
        if (close) widget.onClose?.call();
      },
      child: AnimatedContainer(
        duration: _dragging ? Duration.zero : kSettingsPageSlide,
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _drag, 0),
        child: frame,
      ),
    );
  }

  /// The sheet's drag handle above [panel], as on the other sheets.
  Widget _withHandle(Widget panel) {
    final theme = Theme.of(context);
    final color = theme.bottomSheetTheme.dragHandleColor ?? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        key: const ValueKey('settings-drag-handle'),
        height: kMinInteractiveDimension,
        child: Center(
          child: Container(
            width: _kDragHandleSize.width,
            height: _kDragHandleSize.height,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(_kDragHandleSize.height / 2)),
          ),
        ),
      ),
      Flexible(child: panel),
    ]);
  }

  /// The groups: a heading over each, its lines on a card. TV: the remote
  /// on the line just left, else the first.
  List<Widget> _list() {
    final settings = widget.groups.expand((g) => g.settings);
    final focus = !widget.tv
        ? null
        : settings.whereType<PagedSetting>().where((c) => c.id == _cameFrom).firstOrNull ?? settings.firstOrNull;
    return [
      for (final g in widget.groups) ...[
        _heading(g.title),
        _card([for (final setting in g.settings) _line(setting, focusNode: identical(setting, focus) ? _target(null) : null)]),
      ],
    ];
  }

  /// A choice's page: its options, then what belongs to it. Another
  /// page: its settings on a card (the remote on the first).
  List<Widget> _page(PagedSetting open) => switch (open) {
        PageSetting() => [
            SizedBox(height: UIConstants.s(_kGap)),
            _card([
              for (final (i, setting) in open.settings.indexed)
                _line(setting, focusNode: i == 0 && widget.tv ? _target(open.id) : null),
            ]),
          ],
        ChoiceSetting() => _choicePage(open),
      };

  List<Widget> _choicePage(ChoiceSetting open) => [
        SizedBox(height: UIConstants.s(_kGap)),
        // A page of choices alone: a pick goes back to the list (not on
        // TV, where Back is at hand and the remote would jump).
        _card(_options(open,
            focusNode: widget.tv ? _target(open.id) : null,
            then: open.more.isEmpty && widget.canGoBack && !widget.tv ? widget.onBack : null)),
        for (final more in open.more)
          if (more is ChoiceSetting) ...[
            _heading(more.label),
            _card(_options(more)),
          ] else ...[
            SizedBox(height: UIConstants.s(_kGap * 2)),
            _card([_line(more)]),
          ],
      ];

  /// No heading for an untitled group.
  Widget _heading(String title) => title.isEmpty ? const SizedBox.shrink() : Padding(
        padding: EdgeInsets.fromLTRB(UIConstants.s(4), UIConstants.s(_kSide), 0, UIConstants.s(_kGap)),
        child: Text(title,
            style: TextStyle(
                color: widget.colors['content_secondary'],
                fontSize: UIConstants.s(_kFont),
                fontWeight: FontWeight.w600)),
      );

  /// Lines on a softly rounded card.
  Widget _card(List<Widget> lines) => Material(
        color: widget.colors['card_bg'],
        borderRadius: BorderRadius.circular(UIConstants.s(kSettingsCardRadius)),
        clipBehavior: Clip.antiAlias,
        child: ListTileTheme.merge(
          dense: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: lines),
        ),
      );

  Widget? _icon(String? name, {required bool accent}) {
    if (name == null) return null;
    return AppIcon(name,
        size: UIConstants.s(_kIcon), color: widget.colors[accent ? 'brand_primary' : 'content_secondary']);
  }

  /// [line], faded when greyed out.
  Widget _dimmed(bool enabled, Widget line) => enabled ? line : Opacity(opacity: _kDisabledAlpha, child: line);

  Widget _line(Setting setting, {FocusNode? focusNode}) {
    final colors = widget.colors;
    final fg = colors['content_primary'];
    switch (setting) {
      case PagedSetting():
        final current = setting.current;
        return _dimmed(setting.enabled, ListTile(
          key: ValueKey('setting-${setting.id}'),
          focusNode: focusNode,
          enabled: setting.enabled,
          leading: _icon(setting.icon, accent: false),
          // The name, and the current choice at the right: at most half
          // the line, cut short if longer.
          title: Row(children: [
            Expanded(child: Text(setting.label, style: TextStyle(color: fg, fontSize: UIConstants.s(_kFont)))),
            if (current != null)
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(left: UIConstants.s(_kGap)),
                  child: Text(current,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                          color: colors['content_secondary'],
                          fontSize: UIConstants.s(_kFont))),
                ),
              ),
          ]),
          trailing: Icon(Icons.chevron_right, color: colors['content_secondary']),
          onTap: () => widget.onOpen(setting.id),
        ));
      // Laid out here, not a ListTile: the control may be taller than a
      // line.
      case ControlSetting():
        // Greyed: its control takes no taps, and no focus.
        final control = Focus(focusNode: focusNode, skipTraversal: true, child: setting.control);
        return _dimmed(setting.enabled, Padding(
          padding: EdgeInsets.fromLTRB(UIConstants.s(_kSide), UIConstants.s(4), UIConstants.s(_kGap), UIConstants.s(4)),
          child: Row(children: [
            if (_icon(setting.icon, accent: false) case final icon?) ...[icon, SizedBox(width: UIConstants.s(_kSide))],
            Expanded(child: Text(setting.label, style: TextStyle(color: fg, fontSize: UIConstants.s(_kFont)))),
            setting.enabled ? control : IgnorePointer(child: ExcludeFocus(child: control)),
          ]),
        ));
      case ActionSetting():
        return _dimmed(setting.enabled, ListTile(
          key: setting.id == null ? null : ValueKey('setting-${setting.id}'),
          focusNode: focusNode,
          enabled: setting.enabled,
          leading: setting.danger
              ? setting.icon == null
                  ? null
                  : AppIcon(setting.icon!, size: UIConstants.s(_kIcon), color: colors['status_danger'])
              : _icon(setting.icon, accent: false),
          title: Text(setting.label,
              style: TextStyle(color: setting.danger ? colors['status_danger'] : fg, fontSize: UIConstants.s(_kFont))),
          trailing: setting.opens ? Icon(Icons.chevron_right, color: colors['content_secondary']) : null,
          onTap: setting.onTap,
        ));
      case CustomSetting():
        return Focus(
          focusNode: focusNode,
          skipTraversal: true,
          child: Padding(
            padding: EdgeInsets.all(UIConstants.s(_kSide)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (setting.titled) ...[
                Row(children: [
                  if (_icon(setting.icon, accent: false) case final icon?) ...[icon, SizedBox(width: UIConstants.s(_kSide))],
                  Expanded(child: Text(setting.label, style: TextStyle(color: fg, fontSize: UIConstants.s(_kFont)))),
                ]),
                SizedBox(height: UIConstants.s(_kGap)),
              ],
              setting.indented
                  ? Padding(padding: EdgeInsets.only(left: UIConstants.s(_kIcon + _kSide)), child: setting.child)
                  : setting.child,
            ]),
          ),
        );
      case SwitchSetting():
        return _dimmed(setting.enabled, SwitchListTile(
          key: setting.id == null ? null : ValueKey('setting-${setting.id}'),
          focusNode: focusNode,
          secondary: _icon(setting.icon, accent: setting.value),
          title: Text(setting.label, style: TextStyle(color: fg, fontSize: UIConstants.s(_kFont))),
          value: setting.value,
          onChanged: setting.enabled ? setting.onChanged : null,
        ));
    }
  }

  /// A choice's options, one to a line, the current one checked (its
  /// detail, if any, before the check); the remote starts on it, else on
  /// the first ([focusNode]).
  /// [then]: called after a pick.
  List<Widget> _options(ChoiceSetting choice, {FocusNode? focusNode, VoidCallback? then}) {
    final colors = widget.colors;
    final accent = colors['brand_primary'];
    final at = _startOption[choice.id] ??= choice.options.indexWhere((o) => o.selected);
    final start = at >= 0 && at < choice.options.length ? choice.options[at] : choice.options.firstOrNull;
    return [
      for (final o in choice.options)
        _dimmed(choice.enabled, ListTile(
          key: ValueKey('setting-option-${o.label}'),
          focusNode: identical(o, start) ? focusNode : null,
          enabled: choice.enabled,
          leading: _icon(o.icon, accent: o.selected),
          title: Text(o.label,
              style: TextStyle(color: o.selected ? accent : colors['content_primary'], fontSize: UIConstants.s(_kFont))),
          subtitle: o.note == null
              ? null
              : Text(o.note!, style: TextStyle(color: colors['content_secondary'], fontSize: UIConstants.s(_kNoteFont))),
          trailing: o.detail == null && !o.selected
              ? null
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  if (o.detail case final detail?)
                    Text(detail, style: TextStyle(color: colors['content_secondary'], fontSize: UIConstants.s(_kFont))),
                  if (o.selected) ...[
                    if (o.detail != null) SizedBox(width: UIConstants.s(_kGap)),
                    Icon(Icons.check, color: accent),
                  ],
                ]),
          onTap: () {
            o.onSelected();
            then?.call();
          },
        )),
    ];
  }
}
