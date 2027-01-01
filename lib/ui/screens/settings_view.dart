// The Settings tab: the app's settings as the panels have them (groups
// under headings, lines on cards, a choice's page in place), in a column
// no wider than [kSettingsMaxWidth], centred on a wide screen.
//
// port: ui/views/settings.py (the settings; laid out as v2's panels).

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/build_info.dart';
import '../../core/platform/app_mode.dart';
import '../../core/platform/ui_scale.dart';
import '../../data/images/image_providers.dart';
import '../../data/local/database.dart' show Feed;
import '../../data/local/app_data.dart' show kLocalCoversFolder;
import '../../data/opds/opds_providers.dart';
import '../../data/platform/ui_sounds.dart';
import '../../data/providers.dart';
import '../../l10n/l10n.dart';
import '../components/app_icon.dart';
import '../components/app_storage_comics.dart';
import '../components/confirm_dialog.dart';
import '../components/debug_bar.dart' show showDebugLog;
import '../components/keep_mode_dialog.dart';
import '../components/library_folder_field.dart';
import '../components/scale_stepper.dart';
import '../components/settings_panel.dart';
import '../components/storage_summary.dart';
import '../../data/local/storage_usage.dart' show libraryFolderUsageProvider, storageSummaryProvider;
import '../platform/open_link.dart';
import '../splash_screen.dart';
import '../style/header_theme.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import 'app_shell.dart' show appModeLabel, buildLabel, uiSoundLabel;
import '../licenses.dart';
import 'input_diagnostics_screen.dart';

/// The settings' column is no wider than this: on a wide screen, centred,
/// no long stretched lines.
const double kSettingsMaxWidth = 640;

/// The interface modes' icons; Automatic: the device decides.
const String kAutoModeIcon = 'cpu';
const Map<AppMode, String> kAppModeIcons = {AppMode.desktop: 'monitor', AppMode.touch: 'smartphone', AppMode.tv: 'tv'};

/// Each language by its own name (as language menus show them), for the
/// app's translations.
const Map<String, String> kLanguageNames = {
  'de': 'Deutsch',
  'en': 'English',
  'es': 'Español',
  'fr': 'Français',
  'it': 'Italiano',
  // The one Portuguese is Brazil's.
  'pt': 'Português (Brasil)',
};

/// The Settings tab. [page]: the open choice's page (null: the list), kept
/// by the shell (the remote's Back on TV steps out of it).
/// Sets the interface [mode] (null: automatic). Leaving TV mode it asks
/// to keep the new one, and goes back (the setting as it was) unless Keep
/// is pressed: a remote that can't work the new interface leaves it.
Future<void> changeAppMode(BuildContext context, AppMode? mode) async {
  // The settings screen may be rebuilt away by the change: what is needed
  // after it is taken first.
  final container = ProviderScope.containerOf(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final notifier = container.read(settingsProvider.notifier);
  final before = AppMode.parse(container.read(settingsProvider).appMode);
  final wasTv = container.read(appModeProvider) == AppMode.tv;
  await notifier.setAppMode(mode);
  if (!wasTv || container.read(appModeProvider) == AppMode.tv) return;
  await WidgetsBinding.instance.endOfFrame;
  if (!navigator.mounted) return;
  if (!await askKeepMode(navigator.context, container.read(themeProvider).colors)) await notifier.setAppMode(before);
}

class SettingsView extends ConsumerWidget {
  final String? page;
  final ValueChanged<String?> onPage;
  const SettingsView({super.key, required this.page, required this.onPage});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final colors = ref.watch(themeProvider).colors;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final tv = ref.watch(appModeProvider) == AppMode.tv;
    final s = UIConstants.s;
    // The figures counted once while Settings is shown, not again each
    // time the list comes back from a page (it grew as they came in,
    // pushing the line returned to off the screen).
    ref.listen(storageSummaryProvider, (_, _) {});
    ref.listen(libraryFolderUsageProvider, (_, _) {});
    final mode = AppMode.parse(settings.appMode);
    final detected = detectAppMode(ref.watch(hostOperatingSystemProvider), television: ref.watch(televisionProvider));
    SettingOption option(String label, bool selected, VoidCallback onSelected, [String? icon]) =>
        SettingOption(label: label, selected: selected, onSelected: onSelected, icon: icon);

    final groups = [
      SettingsGroup(l.settingsSectionAppearance, [
        ChoiceSetting(
          id: 'theme',
          icon: 'droplet',
          label: l.settingsThemeMode,
          options: [
            for (final name in kThemeColorHexes.keys)
              option(themeLabel(l, name), settings.theme == name, () => notifier.setTheme(name)),
          ],
        ),
        // Automatic follows the platform; a fixed mode overrides it, e.g.
        // desktop behaviour on a tablet with a keyboard and mouse.
        ChoiceSetting(
          id: 'app-mode',
          icon: mode == null ? kAutoModeIcon : kAppModeIcons[mode],
          label: l.settingsInterfaceMode,
          options: [
            option(l.settingsModeAutomatic(appModeLabel(l, detected)), mode == null, () => changeAppMode(context, null),
                kAutoModeIcon),
            for (final m in AppMode.values)
              option(appModeLabel(l, m), mode == m, () => changeAppMode(context, m), kAppModeIcons[m]),
          ],
        ),
        // TV mode only: a click on each press of the remote (Android).
        if (tv)
          ChoiceSetting(
            id: 'ui-sounds',
            icon: 'volume',
            label: l.settingsUiSounds,
            options: [
              for (final level in UiSoundLevel.values)
                option(uiSoundLabel(l, level), settings.uiSounds == level, () => notifier.setUiSounds(level)),
            ],
          ),
        ChoiceSetting(
          id: 'language',
          icon: 'globe',
          label: l.settingsLanguage,
          options: [
            option(l.settingsLanguageAutomatic, settings.language == kLanguageAuto, () => notifier.setLanguage(kLanguageAuto)),
            for (final locale in AppLocalizations.supportedLocales)
              option(kLanguageNames[locale.languageCode] ?? locale.languageCode, settings.language == locale.languageCode,
                  () => notifier.setLanguage(locale.languageCode)),
          ],
        ),
        // Ctrl + / - / 0 on a keyboard; here for touch screens too.
        ControlSetting(
          icon: 'type',
          label: l.settingsUiScale,
          control: ScaleStepper(
            value: settings.uiScale,
            range: kUiScaleRange,
            onChanged: notifier.setUiScale,
            colors: colors,
            keyPrefix: 'ui-scale',
            downTooltip: l.settingsSmaller,
            upTooltip: l.settingsLarger,
          ),
        ),
      ]),
      SettingsGroup(l.settingsSectionStartup, [
        ChoiceSetting(
          id: 'start-screen',
          icon: 'home',
          label: l.settingsStartScreen,
          options: [
            option(l.settingsStartLastVisited, settings.startScreen == kStartLastVisited,
                () => notifier.setStartScreen(kStartLastVisited)),
            option(l.navLibrary, settings.startScreen == kStartLibrary, () => notifier.setStartScreen(kStartLibrary)),
            option(l.settingsStartCatalogList, settings.startScreen == kStartCatalogs,
                () => notifier.setStartScreen(kStartCatalogs)),
            for (final feed in ref.watch(feedsStreamProvider).value ?? const <Feed>[])
              option(feed.name, settings.startScreen == startFeedScreen(feed.id),
                  () => notifier.setStartScreen(startFeedScreen(feed.id))),
          ],
        ),
        SwitchSetting(
          id: 'startup-animation',
          icon: 'play',
          label: l.settingsStartupAnimation,
          value: settings.startupAnimation,
          onChanged: notifier.setStartupAnimation,
        ),
      ]),
      SettingsGroup(l.settingsSectionLibrary, [
        CustomSetting(
          icon: 'folder',
          label: l.settingsLibraryFolder,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LibraryFolderField(colors: colors),
            SizedBox(height: s(8.0)),
            LibraryFolderUsageView(colors: colors),
          ]),
        ),
        SwitchSetting(
          id: 'allow-non-comics',
          icon: 'file_text',
          label: l.settingsAllowNonComics,
          value: settings.allowNonComics,
          onChanged: notifier.setAllowNonComics,
        ),
      ]),
      SettingsGroup(l.settingsMaintenance, [
        CustomSetting(
          label: l.settingsMaintenanceHint,
          titled: false,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.settingsMaintenanceHint, style: TextStyle(fontSize: s(14.0), color: colors['content_secondary'])),
            AppStorageComicsRow(colors: colors),
          ]),
        ),
        CustomSetting(
            icon: 'hard_drive', label: l.settingsStorage, indented: true, child: StorageSummaryView(colors: colors)),
        ActionSetting(
          icon: 'image',
          label: l.settingsClearImageCache,
          onTap: () async {
            await clearCoverCaches(ref.read(liveCoverCachesProvider), ref.read(coverDiskDirProvider));
            final dataDir = await ref.read(appDataDirProvider.future);
            final coverCacheDir = Directory(p.join(dataDir, kLocalCoversFolder));
            if (await coverCacheDir.exists()) {
              await coverCacheDir.delete(recursive: true);
            }
            ref.invalidate(storageSummaryProvider);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.settingsImageCacheCleared)));
            }
          },
        ),
        ActionSetting(
          icon: 'database',
          label: l.settingsClearDataCache,
          onTap: () {
            clearFeedCaches(ref.read(liveFeedLoadersProvider));
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.settingsDataCacheCleared)));
          },
        ),
        ActionSetting(
          icon: 'action_delete',
          label: l.settingsWipeLibrary,
          danger: true,
          onTap: () async {
            final yes = await confirmDialog(
              context,
              colors: colors,
              title: context.l10n.settingsWipeLibrary,
              message: context.l10n.settingsWipeLibraryMessage,
              confirmLabel: context.l10n.settingsWipe,
              destructive: true,
            );
            if (!yes) return;
            final db = ref.read(databaseProvider);
            await db.delete(db.comics).go();
            ref.invalidate(storageSummaryProvider);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.settingsLibraryWiped)));
            }
          },
        ),
      ]),
      // The rarely needed, each on its own page.
      SettingsGroup(l.settingsSectionOther, [
        PageSetting(id: 'advanced', icon: 'sliders', label: l.settingsAdvanced, settings: [
          SwitchSetting(
              id: 'always-collapse-menu',
              icon: 'chevron_down',
              label: l.settingsAlwaysCollapseMenu,
              value: settings.alwaysCollapseMenu,
              onChanged: notifier.setAlwaysCollapseMenu),
        ]),
        PageSetting(id: 'debug', icon: 'tool', label: l.settingsDebug, settings: [
          SwitchSetting(id: 'debug-zoom', icon: 'hash', label: l.settingsDebugZoom, value: settings.debugZoomLevel, onChanged: notifier.setDebugZoomLevel),
          SwitchSetting(id: 'debug-bar', icon: 'activity', label: l.settingsDebugBar, value: settings.debugBar, onChanged: notifier.setDebugBar),
          ActionSetting(id: 'debug-log', icon: 'terminal', label: l.settingsDebugLog, opens: true, onTap: () => showDebugLog(context, ref)),
          ActionSetting(
            id: 'input-diagnostics',
            icon: 'crosshair',
            label: l.settingsInputDiagnostics,
            opens: true,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const InputDiagnosticsScreen())),
          ),
        ]),
        PageSetting(
          id: 'about',
          icon: 'info',
          label: l.settingsAbout,
          detail: kBuildVersion.isEmpty ? null : kBuildVersion,
          settings: [
            CustomSetting(label: l.settingsAbout, titled: false, child: _about(context, colors)),
            ActionSetting(
              id: 'licenses',
              icon: 'file_text',
              label: l.settingsLicenses,
              opens: true,
              onTap: () => showLicenses(context, version: buildLabel(l), iconSize: UIConstants.s(kLicensesIconSize)),
            ),
          ],
        ),
      ]),
    ];

    final panel = SettingsPanel(
      colors: colors,
      title: null,
      groups: groups,
      page: page,
      sheet: null,
      tv: tv,
      onOpen: onPage,
      onBack: () => onPage(null),
    );
    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: AppBar(title: Text(l.settingsTitle, style: TextStyle(fontSize: headerTitleSize(context)))),
      // Back from a page to the list first (TV: the shell does it).
      body: PopScope(
        canPop: tv || page == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onPage(null);
        },
        // Every line built (not lazily, as a ListView would): the D-pad
        // moves only to what is there.
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: s(8.0)),
          child: Center(
            child: ConstrainedBox(constraints: BoxConstraints(maxWidth: s(kSettingsMaxWidth)), child: panel),
          ),
        ),
      ),
    );
  }

  /// The app: its icon (a tap plays the launch animation), name, build and
  /// the project's home.
  Widget _about(BuildContext context, Map<String, Color> colors) {
    double s(double val) => UIConstants.s(val);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A tap plays the launch animation.
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            key: const ValueKey('about-icon'),
            onTap: () => showSplashAnimation(context),
            child: Image.asset('assets/app_icon.png', width: s(64.0), height: s(64.0)),
          ),
        ),
        SizedBox(width: s(16.0)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appTitle(),
                style: TextStyle(
                  fontSize: s(18.0),
                  fontWeight: FontWeight.bold,
                  color: colors['content_primary'],
                ),
              ),
              SelectableText(
                buildLabel(context.l10n),
                style: TextStyle(
                  fontSize: s(12.0),
                  color: colors['content_secondary'],
                ),
              ),
              SizedBox(height: s(4.0)),
              Text(
                context.l10n.settingsAppDescription,
                style: TextStyle(
                  fontSize: s(14.0),
                  color: colors['content_secondary'],
                ),
              ),
              SizedBox(height: s(8.0)),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  key: const ValueKey('project-home-link'),
                  onTap: () => openLink(kProjectHomeUrl),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Python: the globe icon, the link not underlined.
                      AppIcon('globe', size: s(16.0), color: colors['brand_primary']),
                      SizedBox(width: s(5.0)),
                      Text(
                        context.l10n.settingsProjectHome,
                        style: TextStyle(
                          fontSize: s(14.0),
                          color: colors['brand_primary'],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
