# Desktop parity checklist

The feature checklist for PORT_SPEC.md §9 step 8: the PyQt app's desktop
features, taken from its README, help popovers, reader menu, per-view key
handling, right-click menus and header buttons, each checked against the
Flutter v2 code. When everything here is done, the PyQt app can be retired.

Transient: it goes away once parity is reached.

✓ done · ◐ partial · ✗ missing · ? not yet checked

Audited 2026-12-22 at commit e5bd70b.

## App-wide

| PyQt | Flutter |
|---|---|
| Ctrl+F feeds, Ctrl+L library, Ctrl+Q quit, F / F11 full screen | ✓ |
| F5 refreshes the current view | ✓ catalog page reloads, library rescans, a catalog book's progress reloads, the search dashboard reads its lists again |
| Esc goes back | ✓ catalog pages, search dashboard, library, detail page (the catalog list, as Python, does nothing) |
| (not in Python) Android's back (button or gesture) | As Esc: closes the reader, a dialog or popup, then back a page in the tab shown (select mode left first; in the Library, up a folder); from a tab's first page it leaves the app. Predictive back's peek is kept for top-level pages (the reader) only: on pages inside the tabs it made one gesture close several pages (`lib/ui/style/page_transitions.dart`) |
| H / Ctrl+H: help listing the current view's keys | ✓ each view's title and the keys it handles so far (views add theirs as their keys land), then the common keys |
| Ctrl + / - / 0: UI scaling, saved | ✓ everywhere, the reader included; plus a Settings control for touch screens. F5 here rescans the library (Python: refresh the current view) |
| Window title follows the content | ✓ |
| Quick details popover (catalog, library) | ✓ a word balloon beside the card, tail and box one outline (Python popover_mixin). On phones (not in Python): centred on the screen, without a tail, as it would cover its card anyway |
| (not in Python) Sections' navigation: bottom bar or side rail | Bottom bar on phones in portrait and, in Touch mode, in any window taller than wide (tablets in portrait); the side rail otherwise. Headers still go by width alone |

## Feed browser

| PyQt | Flutter |
|---|---|
| Card size, labels, scrolled/paged mode, facets | ✓ not in Python: the card size is one percentage (60–200 % in 10 % steps; − / + in View options and the library's menu; pinch or Ctrl + wheel on the cards, in the catalog browser and the library), not small / medium / large (a saved size carries over: 70 / 100 / 140 %); covers are 1.5 tall to wide, a portrait cover filling the height (a wider one's sides trimmed), a landscape one the width |
| Header subtitle and breadcrumbs | ✓ the breadcrumb row is a band of its own, and View options' "Show path bar" hides it (until switched: on in Desktop mode, off in Touch mode, phones included; Python has no switch); the refresh button is in the header (Python: the crumb row's end), in desktop mode only: touch pulls the page down |
| Card hover tooltip (BaseCardDelegate.helpEvent: the full primary label) | ✓ every card in the browser and library, on mouse hover only (a touch long press opens quick details) |
| Right-click a card: quick details popup (Details, Select, Download) | ✓ filled in from the manifest; plus a long press on touch |
| Section header menu (Expand All, Collapse All) | ✓ right-click the header, or a long press on touch |
| Select mode, bulk Download (S, D) | ✓ Select Mode button (in ⋮ on phones), click or Space selects, selection bar, Download asks first, Esc leaves it |
| Keys P / T / Z (paging mode / labels / card size) | ✓ Z steps the card size up, Shift+Z down (Python cycles S, M, L) |
| Keys `\` / `[` / `]` (all sections / this section / follow its link) | ✓ the cursor's section, else the first on screen |
| Keyboard cursor: Ctrl+arrows across cards, Enter opens, Menu or Shift+F10 opens its menu, Space selects | ✓ |
| Plain arrows / PgUp / PgDn / Home / End scroll | ✓ (the catalog and the library: keys the cards leave scroll the view) |
| Ctrl+B browse tab, `/` search tab | ✓ |
| Mouse wheel over a carousel scrolls the page | ✓ (checked; a test keeps it) |

## Library

| PyQt | Flutter |
|---|---|
| Folder / grid / group views, group-by options, misc group, label focus, sort | ✓ |
| Cards and grids: the catalog's | ✓ one card painter (`components/book_card.dart`, as Python's BaseCardDelegate) and one grid rule (`components/card_grid.dart`) for both; the library's cards add Python's progress strip (accent bar while part read) and dim a read comic's cover; a read comic's bar is full in the success colour (not in Python). Python's extra gap between the library's cards is not kept: the library looks as the catalog |
| Right-click popup (Details, Select, Mark Read, Mark Unread, Delete) | ✓ |
| Section headers: a series with its issue numbers ("Saga 1-5,7"), Miscellaneous with its count | ✓ as Python's format_ranges; a section keeps its collapsed state as its issues change (Python keys it by the title shown) |
| Group menu (Mark Group Read / Unread, Expand / Collapse All, Delete Group) | ✓ right-click the group's header, or a long press on touch |
| Select mode and bulk delete | ✓ shared with the catalog browser: Select Mode button, the bar under the header (Mark Read, Mark Unread, Delete Selected), check badge; Esc leaves it |
| Sort choice remembered | ✓ under Python's setting names and values |
| Keys P / T / Z / S / D / G / `\` / `[` / `]` and the keyboard cursor | ✓ shared with the catalog browser (`]` does nothing: library groups have no link, as in Python) |
| Scan: CBZ, CBR, CB7, CBT, PDF; ComicInfo.xml; the cover | ✓ archives read natively (no `unrar` or `7z` needed), ComicInfo read in every archive format; PDFs through `pdfinfo` / `pdftoppm` on Linux, pdfx elsewhere |
| A new library folder is scanned | ✓ on choosing it, and when the Library opens |
| (phones) The app's own folder | Until a folder is chosen the library is the app's private storage, shown as "App storage (private)"; the empty Library offers Choose Folder... Leaving it, its comics can be moved along (reading progress kept), deleted or left; Settings' maintenance lists any left. |

## Detail page

| PyQt | Flutter |
|---|---|
| Read, Download, progress, carousels with More | ✓ |
| Keys: R or Enter reads, D downloads, arrows scroll | ✓ as Python's buttons (D: a catalog book not in the library); plus Page Up / Down, Home / End |
| Right-click a carousel card: quick details (Details, Read, Download) | ✓ Read when the book streams; a long press on touch |
| Download: the catalog's link rule (FeedReconciler._find_acquisition_link: direct links, by preferred format; never Buy or Borrow); the size shown | ✓ the same rule as the catalog's cards; the download's size, else the book's (format_file_size) |
| Acquisition notes ("Borrow", "Purchase", unsupported formats, "Page streaming not available") | ✓ under the detail page's buttons, which stay greyed out |
| A catalog book's library copy: found by its download URL (source_url, set when its download finishes), for its file size | ✓ found by its download URL (the feed copy's or the loaded book's), recorded after each scan as Python does after downloads; its file's size is shown. The page stays the catalog's (Read streams, the server's progress); not in Python: a Read Library Copy button in Download's place opens the file (offline; the library's progress), and D does nothing |
| Links row: the book's identifier when it is a web address, then its alternate / related web pages | ✓ |

## Reader

| PyQt | Flutter |
|---|---|
| Keys: arrows, PgUp/PgDn, Space, Home/End, + / - / 0, C, Enter, Esc, H, M, F, I, `[` `]` | ✓ |
| Wheel steps through the page then turns; double-click zoom cycle; drag to pan or turn; cursor hides | ✓ |
| Ctrl+wheel zoom | ✓ (5 % per wheel event about the mouse, as Python's ZOOM_STEP_IN; the earlier note was wrong) |
| Trackpad pinch, two-finger pan with momentum, two-finger page drag | ✓ automatic: real gestures, smooth scroll and wheel notches told apart from the events themselves (PORT_SPEC.md, the trackpad findings); tested on Wayland, X11, Windows 10 and Windows 11; macOS untested |
| Right-click anywhere opens the reader menu | ✓ |
| (not in Python) Touch mode's Tap Page-Turn (Slide, Immediate, Disabled) and Swipe Page-Turn (Slide, Disabled), modelled on Chunky | ✓ in the reader menu, Touch mode only, for every book; defaults: taps Immediate, swipes Slide; Disabled: side taps do nothing (the middle still toggles the overlays), or a drag only pans within the page; continuous mode's strip is unchanged |
| (not in Python) Touch tap zones, modelled on Chunky | ✓ side zones 15 % each by default; the reader menu's Tap Zone Width (Touch mode, every book) offers 5–35 % in 5 % steps; a side tap turns as the finger lifts, even on a zoomed page (no pan step; continuous mode still scrolls), with no double tap there; a middle tap waits 300 ms, and double-tap zoom is middle only. The mouse keeps Python's 20 %, 150 ms guard and stepping |
| (not in Python) Page Scaling > Reset Zoom on Page Turn | ✓ every mode, for every book, off by default (Python keeps the zoom); on, a page change drops a custom zoom for the last chosen fit mode; continuous mode has no turns |
| Zoom level label (Python: in the header when DEBUG is set) | ✓ Settings > Debug > Show zoom level in reader: a badge in the top right of the page, always shown (the overlays hide while zooming), Python's text (int(scale × 100) %) |
| Overlays (header, footer, scrubber): middle tap / Enter toggles them; auto-hide after 8 s | ✓ not in Python (modelled on Chunky, an iPad reader): no auto-hide, nor Python's Auto-Hide Controls option (2026-12-27): they stay until a reading action puts them away; hidden when a book opens (Python shows them); they slide in from the top and bottom edges and out again (400 ms; Python shows and hides them at once); any reading action slides them out at once: a page turn or step by any input, any drag or pinch, a zoom, a fit change, a pan; a turn stopped at the end or start of a book leaves them as they are (Python shows them); on a phone the status bar comes and goes with them, the navigation bar stays hidden |
| R reading flow (left-to-right, right-to-left, continuous) | ✓ |
| L layout (single, double, auto): two-page spreads | ✓ plus new: first page as cover, O offset swap; right-to-left puts the first page on the right; pages matched in height |
| Continuous vertical mode | ✓ plus new: touch side taps and Space scroll most of a screen (mouse clicks jump to the next page's top, as Python); Full Height acts as Fit to Window |
| Background colour modes | ✓ all 12, saved; Custom Color... uses an RGB/hex chooser (no QColorDialog); pages sampled from a 256 px decode |
| De-yellow filter | ✓ (per-channel autocontrast as a colour matrix; levels from a 256 px decode; per session, as Python) |
| Page Quality menu | ✓ |
| Trackpad menu (momentum, basic emulation, setup wizard) | not needed (PORT_SPEC.md: the app tells the input apart itself; only a pad sending its fake glide as real gestures would need a setting, and none has been seen) |
| Book info, next and previous book, scrubber preview, progress sync | ✓ on a phone the book info is the browser's quick details (no cover; the title and subtitle, which the header may cut short) |

## Feeds, search, downloads, settings

| PyQt | Flutter |
|---|---|
| Wording | not in Python: "catalog" everywhere a reader sees it (Python: "feed"; in OPDS a feed is one page of a catalog); "server" only for connection errors. The parser's errors keep "feed" (they are about the document), and a page with no title is still called "Feed" (FeedReconciler, as Python) |
| Add / edit / delete / test feeds | ✓ not in Python: Edit and Delete are in each row's menu (one "more" button) rather than Settings' feed list |
| Catalog icon discovery (_discover_icon): the feed, its authentication document, the site's pages and manifests, well-known paths; on save and Test Connection | ✓ checked live against the Python catalogs (`test/live/live_icons_test.dart`); not in Python: a manifest's icons largest first (Python sorts their size text) and plain before maskable, and a web page never counts as an icon (Stump answers unknown paths with its home page) |
| A catalog's skip_detail_view: opening a book goes straight to the reader if it can stream (DiViNa), reading on through its section, and back to the catalog page after; one that can't stream opens nothing, and its quick details' Details is disabled | ✓ set in the catalog dialog as "Skip book details screen" (Python: only in the config file); Details is disabled for any book that can't stream (Python: OPDS 1.2 ones; for others it does nothing) |
| Catalog dialog (FeedEditDialog): name, URL, auth type, the sign-in fields hidden, Verify SSL, custom headers ("Name: Value" lines, sent with every request after the defaults and before the sign-in); Test Connection, Cancel, Save Feed / Add Feed | ✓ as a "Connection" group, Test Connection at its end (Python: left of Cancel and Save); not in Python's dialog: a "Browsing" group with the paging style and skip-detail settings |
| Feed list keys: arrows, Enter, A adds | ✓ plus Page Up / Down; the current feed has the card cursor's ring (desktop mode) |
| Browse and Search tabs in a catalog, each with its own pages | ✓ the same on every size; the tabs show when Search is opened (Browse's header search icon, shown when the catalog can search, or `/`) until their close button hides them (back on Browse; Search keeps its pages) or the catalog is left; back goes within the tab, from Search's start to Browse, then out of the catalog; tapping the tab shown returns it to its start |
| Search history and favourites | ✓ kept per catalog, as Python's feed profile |
| Search keys: `/`, arrows between lists, D deletes, P pins | ✓ |
| Downloads view | ✓ as Python: a header button (badge: downloads under way) opening the list (popover; bottom sheet on phones), no tab. Shown only while there are downloads, in catalog and Library headers. Retry for a failure (not in Python) |
| Theme, library folder, clear caches, wipe database | ✓ not in Python: Dark Teal (the default) and Light Teal, from the icon's teal and cream. Change Folder... opens the system's folder dialog (desktop) or Android's folder chooser, which grants the app that folder (it lasts across restarts); iOS keeps the app's own folder, shown with how to add comics to it in the Files app |
| Allow non-comic downloads | ✓ Settings > Misc.; the browser, detail page and quick details |
| About section | ✓ icon, text and link as Python (the link opens on phones too); the version from pubspec.yaml, the commit and date, stamped by `tool/build.sh` (a build without them says "Development build") |

## Packaging

| PyQt | Flutter |
|---|---|
| MSI / WinGet, deb / APT, AppImage, Homebrew / DMG | ✓ the Build workflow makes an MSI and portable zip (with Microsoft's C++ runtime), a deb, an RPM, an AppImage and a Flatpak bundle (installed without a repository; tried on a Steam Deck, 2026-12-29), a signed APK, an unsigned IPA and a macOS zip; WinGet, APT, Homebrew and DMG later, if at all |

## Planned order

1. ~~Reader: right-click menu, R / L keys with spreads and continuous mode, then backgrounds, de-yellow and page quality.~~ Done.
2. ~~App-wide help (H) and UI scaling.~~ Done.
3. Browser and library: keyboard control and right-click quick details, then bulk select and download in the browser.
4. The rest, then packaging.

## Fine-tuning (later)

Not parity items: things to settle once the pieces are in place.

- Launch animation (Touch mode; `lib/ui/splash_screen.dart`, made by `tool/make_splash_gif.py`): shave a bit off its timing (now 4.2 s), and add a setting to skip it.
- Launch animation, maybe: draw it in Flutter rather than as a GIF (sharp at any size), possibly starting from the Android launch screen's icon and flowing on from there.
- Detail page: the cover-on-top layout question.
- Detail page pills: a pill that leads nowhere uses Python's fixed neutral greys on every theme (`kStaticBadgeFill` / `kStaticBadgeEdge` in `lib/ui/components/meta_badge.dart`); maybe take them from the theme instead.

## Experiments (after parity)

Noted 2026-12-24.

- Card painting without the borders.
- Card size, maybe: the cover shape as a setting (Stump offers 1.6, 1.5 and sqrt 2; ours is fixed at 1.5).
- OPDS2 browsing: a feed's top-level navigation shown as a vertical list rather than a grid.
- Keeping a download's catalog metadata (noted 2026-12-26): a book downloaded from an OPDS feed often has better metadata in the feed (title, authors, series, summary, subjects) than in the file, especially PDFs and EPUBs, which may have none or junk (an InDesign file name as the title). Ways to keep it, to try: written into the file (ComicInfo.xml added to a CBZ, or embedded in / the info of a PDF; changes the user's file), kept only in the app's database (simple, but lost on a rescan of another device or a fresh database), a sidecar file next to the book (e.g. `<name>.ComicInfo.xml`; portable, but clutters the folder), or just naming the downloaded file from the feed's metadata in a form the filename parser reads (e.g. `Series #N (Year).pdf`; nothing extra to store, the name survives everywhere, but holds only what a name can: series, issue, year, title). That name could be extended with a few more basic fields (author, publisher), a middle way between a bare name and the other options: a readable name that still carries most of what matters. comicfn2dict reads series, volume, issue, year, title, format and scan info, so extra fields need a convention of our own that stays readable by it (other tools would ignore or misread them). Then where it ranks against the file's own metadata and the file name.
- Comic EPUBs (noted 2026-12-25): downloaded EPUBs are not listed in the library (nor in Python, which lists cbz/cbr/cb7/cbt/pdf: beyond parity). List `.epub`, and read the image-only kind (fixed-layout comics: each page one image) through the archive reader, in spine order; other EPUBs say they can't be read.
- Languages (noted 2026-12-25): the interface is English only, as in Python (beyond parity). Add `flutter_localizations` and `.arb` translation files (generated code), declare the supported languages, and move the interface text into them (the `k...` string constants first, then the inline `Text('...')`). Replace the hand-written English month names in `core/metadata/formatting.dart` with `intl`'s `DateFormat`, which brings each language's month names and date order. (Done 2026-12-28: the app sets `Intl.defaultLocale` from its own language.) Until then, keep new interface text in named constants.
  - Done (2026-12-28), step 1: the tooling. `l10n.yaml`, `lib/l10n/app_en.arb` (English, the template: every message with a description for translators), the generated `app_localizations*.dart` (committed: `tool/build.sh` builds with `--no-pub`), `context.l10n` (`lib/l10n/l10n.dart`; English for a widget pumped alone in a test). The app gives Flutter its delegates and languages. Moved: the navigation items, the Library screen.
  - Done (2026-12-28), steps 2-7: every screen (catalogs, search, details, reader, Settings, the shared parts and dialogs), and `test/l10n/hard_coded_text_test.dart`, which fails on English written into `lib/ui` (developer tools exempt: the debug bar, input diagnostics). Choice names come from the UI (`reader_labels.dart`, `appModeLabel`, `uiSoundLabel`, `themeLabel`, `creditRole`); the core's enums keep only stored values. The window title's sections are keyed by number.
  - Still English: text made below the UI (`lib/core`, `lib/data`): download and catalog errors (a connection test's own error text too), acquisition notes, the metadata's size formatting; the Linux desktop entry's comment; the command line's --help. The hard-coded-text check covers `lib/ui` only.
  - French (2026-12-28): a first draft of every message (`app_fr.arb`), for a fluent speaker to review; iOS and macOS list it. Later: who translates (machine drafts reviewed by speakers, or a hosted service like Weblate); right-to-left languages (mirroring).

## To do

Regrouped 2026-12-27, in order.

### Before the first beta

- Windows touchscreen (low priority; noted 2026-12-29, keylime, Windows 10): pinching to zoom in the reader turns pages rapidly. Not investigated yet; the user will try the same touchscreen on Linux to see whether it's Windows' touch input or the reader's gestures.
- TV mode (noted 2026-12-25): reading with a standard TV remote (Android TV / Google TV). Flutter gets the D-pad as arrow keys and the centre button as `select`, so the reader's keys mostly cover it: Left/Right turn (or step a zoomed page), Up/Down pan or scroll, Back leaves (already handled). Reader gaps: handle `select` (toggle the overlays; we handle Enter only), zoom with no zoom keys (long Select to cycle the levels, or the menu), the overlays, menu and scrubber reachable by D-pad focus with a visible focus, optional media keys (play/pause, rewind/fast-forward for pages). The wider job: D-pad focus and focus highlights across the library, catalogs and Settings (the card grids' keyboard cursor helps), text entry by the TV's on-screen keyboard, and the Android TV manifest (leanback launcher entry, banner, touchscreen not required); perhaps a third Interface Mode (TV) with larger text. Step 1 done (2026-12-27): TV as a third Interface Mode (`--mode=tv|desktop|touch` for one launch, e.g. from Steam on a Steam Machine with Steam Input mapping the controller to arrows, Enter and Esc; automatic on Android TV, with the TV launcher entry and banner); in the reader Select zooms (held: the bars), an arrow with nothing to pan its way (Up / Down at fit, Left / Right in continuous mode) acts on release, and held shows the bars (2026-12-30), Back fits then leaves, held arrows pan but never turn, the bars take D-pad focus (ringed; the scrubber moves through the book); Show Page Number on Turn (on in TV mode). Step 2 done (2026-12-27): the library and catalog grids follow the D-pad (the cursor always on, starting on the first card; Back goes back); Left from a row's start reaches the side rail and Up from the top the page header (both ringed, the card cursor hidden meanwhile); Up from a section's top row reaches its More button; header pop-ups open focused; the UI scale is the setting times the window's height over 540. Step 3 done (2026-12-28): catalog setup from another device (the Catalogs header's QR button; the app serves a page at a one-time code, shown as an address and a QR code; each change accepted on the TV; stored secrets never sent; plain HTTP, HTTPS with a self-signed certificate later). Tried on a Chromecast with Google TV (2026-12-28): TV mode starts by itself; the remote's Select now opens everywhere (catalog list, cards, search history, the detail page); its Back on a section's first page goes to the rail (from the rail it leaves); voice search works. Later: Settings by D-pad (after its layout changes) and the detail page beyond Back (its buttons and carousels). TV to-do (2026-12-28):
  - Done (2026-12-28): click sounds on each D-pad, Select and Back press in TV mode (one app-wide listener that never takes the key; a held key clicks once). Our own click (tool/make_ui_click.py), played by Android's SoundPool (MainActivity.kt; nothing on other platforms); Settings > Interface Sounds (TV mode only): Off, Imperceptible, Quiet (the default), Normal. Meant also to keep awake a receiver with an auto-standby on no audio: the Chromecast set-up here went to standby about 15 minutes after start-up, most likely the stereo's doing over HDMI-CEC (Imperceptible is to try that alone). A Back that arrives only as a system back (no Back key first: an app opted in to Android's newer back handling) would not click.
  - Done (2026-12-28), works on the Chromecast: typing. The TV's on-screen keyboard opened but got no text, and the D-pad moved behind it (confirmed on the Chromecast; flutter/flutter#177360: low-memory Google TVs refuse a keyboard session to a view that isn't a text editor, and FlutterView never says it is one). On a TV, a tiny view inside FlutterView (MainActivity's EditorProxy; Plezy's idea, our code) holds Android's focus and says it is a text editor while a Flutter text field has the focus (lib/ui/keys/tv_text_input.dart tells it), handing the keyboard Flutter's connection.
  - Done (2026-12-28): Select and Back app-wide. Flutter's default shortcuts already make Select (and a controller's A) press a focused button, menu item or pop-up; our own key handlers' set (kTvActivateKeys) now has a controller's A too. Back stays Android's: the remote's Back (and a controller's B) becomes a system back, which every page handles; catching the key in Flutter would stop that on pages that don't.
  - Done (2026-12-28), untried on such a remote: remotes that send Select with a Ctrl key's scan code (Mi Box), which Flutter then thinks never comes up: the activity strips the scan code.
  - Done (2026-12-28): TV detection also by the TV and leanback features and Fire TV's; never a car. Not by a missing touchscreen (a Chromebook).
  - Done (2026-12-28): reader: the remote's Back (a system back on Android) puts away a panel, then the bars, then a zoom, then leaves (the bars' Back button leaves at once); Up / Down at fit no longer bring up the bars (the menu button then had focus, and the next Select opened the menu).
  - Done (2026-12-28): Settings by D-pad: Up / Down run through every control, out of a text field too (Flutter's directional focus ignores a press made in one; kTvUpDownShortcuts); the page is built whole (a lazy list has no controls below the screen to move to). Back goes to the rail. Settings' layout is still to change.
  - Done (2026-12-28): the library folder on Google TV, which has no folder chooser ("You don't have an app that can do this"): Android is asked at start-up whether one answers (MainActivity's hasChooser); without, Settings shows the app's folder alone and the empty library doesn't offer to choose one.
  - Done (2026-12-28): the detail page by D-pad: it starts on its main button (Read); the arrows move between its controls (the header's Back, the buttons, each carousel's See All and cards, a focused card ringed as at the cursor); Down from the header goes to the main button; with nothing further up or down the page scrolls; Left with nothing to the left goes to the rail; Select on a control is the control's (the page's Read waits for the page itself).
  - Done (2026-12-28): reader: a long Select brought up the menu as well as the bars (the bars gave the menu button the focus mid-hold, and the hold's repeats pressed it): the focus now moves only once Select is let go (afterTvSelectReleased). The menu, opened from code, now puts the focus on its first entry.
  - Done (2026-12-28), to be tuned on the TV: the zoom centre (TV mode only). The zoom cycle is unchanged (Select: fit, then each level, then fit; Back: fit). A pan at any level sets the page's zoom centre (the point then in the screen's middle), and every level puts it in the middle, within the page's edges; only a pan changes it, so the levels land in the same places every time round. Until the first pan, a zoom starts from the top corner where reading starts. Another page forgets it. The third level (2.5x fit page) is capped, where it would run past the screen's sides, to 95% of the screen's width (a wider, older portrait page; a modern one at 2.5x already has a thin margin each side); only where the cap falls between the second level and the third, so not for a landscape page.
  - Long Select for a card's menu: on hold. A card's "menu" is its quick details, which TV mode does without.
  - Done (2026-12-28): the detail page, tried on the Chromecast: a book read from its details reopened on the reader's first Select (the page below took the focus back to Read on every rebuild): it now starts its focus once, and only as the top page. Its filled buttons, barely tinted when focused, are ringed in the text colour (the brand's would vanish against their fill). Select on the page itself (while it loads) no longer reads: Read is Read's alone.
  - Done (2026-12-28): search by D-pad. The box's arrows leave it (Right: the search button; Left: the rail; Up: the header); the header is a TvHeader (Down back to the box: it was a trap); a row's star and x are reached with Right (ringed), Select presses the one ringed, Right from History's last goes over to Favorites, Left from a query to the rail; Down past History's last row reaches Clear History.
  - Done (2026-12-28), to be judged on the TV: the detail page's link pills (credits, publisher, subjects) take the D-pad's focus, ringed; Down moves a row at a time (the pills are placed by position), Right and Left along a row, Select opens the pill's catalog page. If many rows prove tedious: one "Filters" button opening a list instead.
  - Done (2026-12-28): the catalog list in TV mode has no Add button and no Edit/Delete menu on each catalog (their dialog wants typing; the QR setup does both). To restore if that dialog is made usable by remote.
  - Done (2026-12-28): a section's header shows again when the card cursor moves up (or left) onto its top row (it scrolled only the card into view, leaving the header just off screen): the catalog browser's and the grouped library's headers register with the cursor (CardSectionHeaderTarget). Every mode. No collapsing in TV mode: View Options there has no Expand all / Collapse all (a header takes no focus, so a collapsed section couldn't be opened again).
  - Done (2026-12-28): a large UI scale (TV mode full screen on a 2560 x 1440 monitor: 2.67; or Ctrl +): AppIcon without a size took a fixed 24 (the rail's and the headers' unsized icons stayed small): it now takes the surrounding icon size, as an Icon does; wider layouts' header height and icon size follow the UI scale (at 1, Flutter's defaults); the downloads button's icon has the header's size; the rail's selected icon is 24 as ever drawn (it asked 28); TV mode has no rail selection pill (Flutter's is a fixed 56 x 32).
  - Done (2026-12-28): select mode by D-pad (the catalog browser, search results, the library): Select marks a card instead of opening it (held: once); the selection bar is a row (TvRow, as the header) between the header and the cards: Down from the header and Up from the top row reach it, Up from it the header, Down the cards.
  - Done (2026-12-28): a more modern look for the setup page served to another device: an app bar, catalogs as cards, the form in sections (Catalog, Sign-in, Options) with switches, only the chosen sign-in method's fields (CSS :has; older browsers show all), the app's Light and Dark colours as the phone is set, a clear result card. The header has the app's logo (served under the code) and the device's name (Android's device name, as a Google TV's settings show it, else its model; elsewhere the host name); the notes say "ComicCatcher on <device>" where they said "the TV". Still HTML and CSS alone: no scripts, nothing from the internet.
  - Done (2026-12-30): adding comics from another device (the TV library header's QR button). The same kind of page (one-time code, address and QR code, shared look: `page_server.dart`); files chosen there are PUT one at a time with a progress bar each (a small script of the page's own, nothing from the internet), written to a temporary folder, then put in the library's top as a finished download is ('Name (2).cbz' when taken), then scanned. Comic files only (CBZ, CBR, CB7, CBT, PDF). Not asked on the TV (adding changes nothing already there); the TV lists the files added.
  - Done (2026-12-30): the pages' addresses are easier to type: a 4-character code (was 8; the threat of guessing on a home network is small, and a code does nothing against anyone listening, plain HTTP showing it) and port 8642 when free (else a free one, as before).
  - Done (2026-12-30): a Use HTTPS switch on both screens (off by default; the page listens again at once, the same port and code). The install makes its own self-signed certificate (EC P-256, 10 years, `basic_utils`) the first time it is turned on and keeps it in the app's data folder (not one shipped in the app: its key would be in every copy); the browser warns once per device, which the note under the address says. Not for now: media keys (the remote is D-pad only).
- TV rail (noted 2026-12-29; put off): the rail's look in TV mode is off on the Steam Machine, the Chromecast and a PC. Found so far: the rail's indicator (the pill) was switched off in TV mode (`useIndicator: !tv`, app_shell.dart, 2026-12-27), a workaround rather than a fix: Flutter draws it at a fixed 56 x 32 (and spaces the items by fixed 16 px), which our UI scale (`s()`, which TV mode multiplies by the window height over 540) doesn't reach, so at TV scale the pill and the gaps no longer fit the larger icons. With the indicator off, Flutter also stops giving the hover and focus shade its stadium shape, so it shows as a plain 56 x 32 rectangle behind the icon. Not a Flutter bug as such (Flutter's rail alone centres the shade, even with 48 px icons; unchanged in Flutter's latest and in material_ui; issue #138392 is the shade's shape and colour not being settable). Still unknown: the window size and scale the Steam Machine (4K TV) and the Chromecast actually report; the photos show the shade larger relative to the icon than a 1080p test does. A proper fix starts by turning the indicator back on, then either a rail whose every size goes through the UI scale or TV scaling through the device pixel ratio (as Android TV does), so Flutter's fixed sizes scale too. The Settings fixes of the same day (back icon, Esc, the TV line kept on screen) are still to try on the TV.
- Version numbers (decided 2026-12-30): plain `MAJOR.MINOR.PATCH` on every platform (the MSI, iOS and `.deb` take no `-beta` suffix); an odd minor is a beta, an even one a release (fixes to a release bump the patch: `1.2.1`). Betas reach testers by channel (a GitHub pre-release, TestFlight, a Play testing track). The build number (after `+` in pubspec.yaml) goes up with every build given out (Android and iOS need it). First: `0.9.0` betas, then `1.0.0`; higher than the Python app's 0.7.5, so the MSI replaces it. The test installs at 1.0.0 (keylime's MSI) are uninstalled by hand.
- Done (2026-12-30): releases from a tag. `tool/release.sh` tags pubspec.yaml's version (refusing uncommitted or unpushed work, a version not higher than the last tag's, a build number not higher) and pushes the tag to the public repo; the Build workflow checks the tag names that version, builds Linux, Windows and Android, and makes the GitHub release (a pre-release for a beta). Not yet: the .ipa on the release (iOS isn't built for a tag; the SideStore source would point at it), and the workflow's copy on main (only the "Run workflow" button reads it; a tag runs the tagged commit's copy) until v2 takes over main.
- The Flutter upgrade (deferred until now).
- Google Play (for a public beta): a Play Console developer account (one-time fee, identity check; new personal accounts need a closed test with enough testers for two weeks before going public, so check the current rules); an app bundle build (`flutter build appbundle`, the same key, or Play App Signing) next to the APK. Play splits it per processor type, so testers get the small download.

### After the first beta

- More than one library folder (2026-12-29; one of the Android readers does it): Add Folder... beside the library's folders, each its own top level in the Folders view, one of them the download folder; a scan per folder, so a missing or empty one (an offline drive) leaves the others' comics alone. On iOS it's the way to reach a folder outside the app's own: Add Folder... with Apple's folder chooser (UIDocumentPickerViewController for folders), e.g. a folder shared with another reader such as Chunky, as several readers share one on Android. Local folders only (on the device): the app can tell after picking and decline others, sparing iCloud's not-yet-downloaded files and network drives. The app keeps access only through a security-scoped bookmark, renewed on each launch, much like Android's granted folders (a store reading through it). Today the app's own folder is the library, shared in the Files app.
- Filename parsing (noted 2026-12-26): we take only title, series, issue and year from a file name; comicbox uses comicfn2dict (volume, issue counts, dates, format, scan info, publisher, series/title splits). comicfn2dict is GPL-3.0-only: a port, even as its own Dart package, makes the app GPL when distributed (Dart compiles everything into one binary), and GPL apps conflict with Apple's App Store terms. Options: (1) ask its author (ajslater, who licenses comicbox as LGPL) to allow a Dart port under MIT/Apache, then port it faithfully with its tests, as a separate package; (2) write our own parser doing the same jobs (checked against the Python library, no copied code); (3) extend today's parser with volume, "of N" counts, publisher and dates. The app is Apache 2.0 (v2 on the public repo, 2026-12-27). The choice of option waits on the App Store plans (a GPL port rules the App Store out).
- macOS (decided 2026-12-26): not sandboxed, a direct download (the Build workflow's macOS checkbox makes a zip, signed ad hoc, not notarized; one app for Intel and Apple Silicon, built on the public repo 2026-12-27). Someday, with a Mac: run it, and raise the minimum to 13.0 (SQLite and objective_c need Ventura, PDFium Monterey; the project claims 10.15; a 2012 Intel Mac mini would need OpenCore Legacy Patcher). The Mac App Store would need the sandbox back, and with it a security-scoped bookmark for a folder chosen outside it (else readable only until the app quits).
- iOS install (noted 2026-12-26): the Build workflow's iOS job makes an unsigned .ipa; sideloaded from Linux with iloader (signs with a free Apple ID; the app lasts 7 days, then re-sign). The App Store or TestFlight needs a paid Apple developer account. For the first betas (decided 2026-12-27): publish the unsigned .ipa with a SideStore source (the AltStore-format JSON file listing the app, its versions and the .ipa's address), so testers add the source in SideStore and it signs the app with their own Apple ID.
