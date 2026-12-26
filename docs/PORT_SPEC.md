# ComicCatcher Flutter — Port Spec & Plan (v2)

**Status:** Draft for review
**Branch:** `v2` (based on `devel`). When v2 is solid, the current `main` gets renamed to a mothballed branch and `v2` becomes `main`.
**Reference implementation:** the PyQt app in `../comiccatcher`. Its `docs/DESIGN.md` is the architecture reference, and its code is the **behaviour spec**.

---

## 1. Why a v2

The first Flutter port carried over the *screens* but not the *behaviour* underneath them. The data layer came across reasonably well. The three things that make ComicCatcher worth using did not: the feed engine, the metadata model and the reader.

v2 reverses the order of work:

1. **Logic before widgets.** Port the behaviour as plain Dart with no Flutter imports, and test it.
2. **Parity is tested, not eyeballed.** The same fixtures go into the Python and Dart code, and the outputs must match.
3. **The Python app is the spec for *what*, not for *how*.** Desktop interaction patterns (mouse, trackpad, keyboard) are reinterpreted for touch, not copied. Where the Python controls are weak, v2 is allowed to do better.

## 2. Product principles

- **A first-class, standards-only OPDS 2 client.** No server-specific APIs. Use OPDS 2.0 + DiViNa for streaming, the OPDS Progression proposal for read position, OPDS Authentication for login, and facets, groups and pagination as the specs define them. Server quirks get fixed in the reconciler (normalisation), never by calling a proprietary endpoint.
- OPDS 1.2 (Atom + PSE) is supported **from the start** (decided), through the same normalised model, as in Python. It is secondary: it must not distort the OPDS 2 design.
- **Comics first.** It is not a re-fitted e-book reader.
- **Fast with large catalogs.** Feeds with tens of thousands of entries must scroll and jump instantly.
- **Metadata drives browsing and presentation,** for both catalog and local comics.
- **The reader is the product.** It is judged by many small details, and on touch those details must be as polished as the desktop app's mouse and trackpad handling.
- **One app for mobile and desktop.** v2 is meant to replace the PyQt app eventually, so the desktop feature set must not be lost. Touch polish comes first, but nothing may be designed in a way that rules out desktop parity later (see §4 "Input model").

## 3. Targets

| Target | Priority | Notes |
|---|---|---|
| Android (phone + tablet) | Primary | Touch polish is judged here first |
| iOS / iPadOS | Primary | |
| Desktop (Linux, Windows, macOS) | Primary (polish later) | Must reach full PyQt feature parity before the PyQt app is retired. It works throughout development but gets polished after the touch milestones. Linux desktop is also the **development loop** (hot reload, real network and filesystem). |
| Web | Deferred | Would need a local helper process (CORS, filesystem, CBR). Network and file access sit behind interfaces so it stays possible later. |

## 4. Architecture

```
lib/
  core/        Pure Dart, no Flutter imports. Fully unit-tested. Mirrors the Python logic.
    opds/        models, OPDS 2 JSON parser, OPDS 1.2 Atom parser, auth document
    feed/        FeedReconciler → FeedPage / FeedSection / FeedItem, main-section heuristic
    paging/      sparse page model, page-range math, fetch prioritisation
    metadata/    unified ComicMetadata, label generation, credits/roles
    reader/      ReaderSession, spread pairing, smart-scroll/pan state machine, fit math
    library/     grouping, sorting, folder/flat/grouped models
  data/        I/O: HTTP client + auth, image cache, archive/PDF access, DB, downloads, progression sync
  ui/          Flutter widgets only. No business logic.
    feed/  reader/  detail/  library/  shell/  theme/
```

Rules:
- `core/` may not import `package:flutter`. This keeps it fast to test and portable (for example to a web helper later).
- Every rule in `core/` cites the Python function it ports (`// port: feed_page.py FeedPage.main_section`), so drift can be audited.
- State management stays Riverpod (already in place). Drift stays for SQLite.

### Input model (applies to every screen)

Each input device is an *adapter* that turns events into the same set of **intents**. Neither the UI nor `core/` knows which device an intent came from.

```
touch (tap zones, swipe, pinch, double-tap)  ─┐
mouse (click, drag, wheel, right-click)      ─┤
trackpad (pan/zoom pointer events)           ─┼─▶ intents ─▶ core state machines
keyboard (Shortcuts/Actions)                 ─┘
```

- **Reader intents**: `next`, `prev`, `smartStep(forward|back)`, `panBy`, `zoomAt(focal, scale)`, `cycleZoom(at)`, `cycleFit`, `cycleLayout`, `cycleFlow`, `swapSpreadOffset`, `goTo(page)`, `firstPage`/`lastPage`, `adjacentBook(dir)`, `toggleChrome`, `showInfo`, `showSettings`, `toggleFullscreen`, `exit`. These cover the whole Python keyboard and help-popover map, so desktop parity means writing adapters rather than redesigning anything.
- **Browser intents**: activate, show mini-detail, context menu, toggle selection, move focus (by row, column, section), cycle display mode, card size, labels, grouping, collapse/expand section, follow a section's link.
- Every widget handles keyboard focus from the start (Flutter `Focus`/`FocusTraversalGroup`), even before the desktop keyboard map is built out.
- Pointer-only affordances are designed in from the start and simply not shown on touch: hover states, right-click context menus, a wheel that runs smart scroll, and tooltips.
- **Layouts adapt by window size, not by platform.** A resizable desktop window moves through the phone, tablet and desktop layouts, and does so smoothly.

### What to keep from the current `devel` code

Each of these is kept **only after it passes parity tests against Python fixtures**. Otherwise it is rewritten.

| File(s) | Plan |
|---|---|
| `data/models/opds.dart`, `data/api/opds_parser.dart` | Move to `core/opds/`. Verify against Python models with the crawl fixtures. |
| `data/api/opds_client.dart` | Keep. Put it behind an interface. |
| `data/api/progression_sync.dart` | Verify that the locator and flat formats and the debounce match `progression.py`. |
| `data/api/download_manager.dart` | Keep. Fix the failing test. Port the filename rules from `download_manager.py`. |
| `data/local/comicbox.dart`, `archive_reader.dart`, `library_scanner.dart`, `database.dart` | Verify against `local_comicbox.py` (flatten) and `local_db.py` |
| `data/api/icon_discovery.dart` | Keep as is |
| All of `ui/` | Use as reference only. Rebuild against this spec. |
| `bad-refactor` branch (`feed_reconciler.dart`, `feed_page.dart`, `feed_tab_content.dart`) | Use as reference only. The reconciler gets re-ported fresh against the fixtures. |

Health of `devel` when v2 branched: `flutter analyze` reported 7 errors (`feed_tab_content.dart` was missing), and `flutter test` had 19 passing and 2 failing. Step 0 fixed both (see §9).

## 5. Test & parity strategy

- **Reconciler parity.** `comiccatcher/tests/reconciler/fixtures/{raw,expected}` already holds raw feed → expected report pairs for Codex, Komga, Stump and Lirtuel, including paged scrolling pages. A Dart test feeds each raw file through the Dart reconciler and compares the result with the same report shape. New fixtures come from the crawl sets in `cc/test/feeds/crawls/` (about 8.7k files).
- **Golden outputs from Python.** `comiccatcher/tests/golden/dump_golden.py` writes JSON to `test/fixtures/golden/` (loaded by `test/support/golden.dart`). It covers:
  - the pure functions: labels, comicbox flattening, series text, credits, dates, file sizes, progression status, `format_opds_publication` across every publication in the fixtures, and the `reader_logic` functions, including scripted `ReaderSession` runs;
  - the reconciler fixtures: the existing summary report, the **full** reconciled `FeedPage` with every item's fields, and the chosen main section, each with `allow_non_comics` both off and on.

  Logic that is embedded in Qt widgets has no Python function to call: the page-range and fetch-priority maths in `_handle_fetching`, smart pan, and spread pairing. For those, Dart tests are written by hand from the Python code. Regenerate the goldens whenever the Python logic changes:
  ```
  cd comiccatcher
  QT_QPA_PLATFORM=offscreen <venv>/bin/python tests/golden/dump_golden.py --out ../comiccatcher_flutter/test/fixtures/golden
  ```
- **Goldens record what Python does now, not what it should do.** The Python regression case `scrolling/codex_p3` (the last page of a paged Codex feed) currently fails: the expected file says "Virtualized Grid", but the code reports "Static Mode". The goldens capture the current behaviour; see open question 6.
- **Reader logic** is unit-tested as a state machine, matching Python's `test_reader_logic_unit.py`, which includes a fuzz test.
- **Widget and golden-image tests** for cards, sections and the reader chrome at phone, tablet and desktop sizes.
- **`integration_test`** on Linux desktop against recorded feeds, with a live-server smoke run used when needed.
- **On-device checks** for every reader milestone. Touch feel cannot be judged on desktop.

## 6. Pillar 1 — Feeds that stay fast at any size

### Behaviour to keep exactly (from `feed_reconciler.py`, `feed_page.py`, `scrolled_feed_view.py`, `feed_browser_model.py`)

- **Reconciliation** of any OPDS feed into `FeedPage → FeedSection[] → FeedItem[]`:
  - Sections come from root publications and navigation, and from each group's publications and navigation.
  - Each section records its `source_element` (for example `root:publications`, `group[n]:navigation`) and gets a stable `section_id`, so it can be matched across pages.
  - Section layout is RIBBON (horizontal) or GRID (the main content).
  - Pagination metadata is captured: `numberOfItems`, `itemsPerPage`, `currentPage`, `next`/`first`/`last`. The paging template is derived, along with whether pages start at 0 or 1, whether paging is offset-based, and the URL of the first page.
  - A stable logical feed ID is derived from `self` and `first`, with URL normalisation.
  - Search templates are found (OpenSearch and templated links).
  - Acquisition links and the reasons a book can't be acquired are worked out, including the `allow_non_comics` filter.
- **Main-section heuristic** (`FeedPage.main_section`): an explicit ID wins. Otherwise only paginated feeds qualify. Candidates are taken in tiers: sections whose length exactly equals `itemsPerPage` first, then partial matches. Within a tier the source priority is root pubs > root nav > group pubs > group nav. Then come the "single content section" rule and the "last page" rule. This is subtle and covered by fixtures. Port it literally.
- **Three scroll modes**, chosen per feed:
  1. **Sparse grid.** The server reports totals up front. The full grid is laid out immediately with placeholders, and pages are fetched as they come into view.
  2. **Infinite grid.** There are no totals, so `next` pages are appended to the main grid.
  3. **Infinite sections.** `next` pages bring whole new sections, which are appended.
  - A paged (dashboard) view remains an optional alternative.
- **Sparse fetch rules** (`_handle_fetching`):
  - Compute the visible item range and convert it to pages.
  - Add ±`SPARSE_FETCH_BUFFER` pages around it.
  - Cancel in-flight fetches for pages outside that buffer.
  - Fetch first the pages that are strictly visible, ordered by how many visible items each has. Buffered pages come after.
  - Cap concurrent fetches at `MAX_CONCURRENT_FETCHES`, and debounce while scrolling.
  - When building page URLs, page 1 uses `first_page_url`. Other pages use offset or page-number substitution.
  - Every fetch is tagged with a context ID, and results from a stale context are dropped.
- When a fetched page arrives, its items are matched to the main grid by `section_id`, with the heuristic as fallback.
- The pages next to the current one, and the last page, are prefetched.
- Covers are requested only for visible cards. Sections can be collapsed, and that state is remembered per feed.

### Flutter design

- A single `CustomScrollView`, with a sliver per section header, ribbon and grid.
- Grids use `SliverGrid` with a **fixed cell extent**, computed from card size and width. Offsets are then O(1): jumping to item 25,000 or dragging the scrollbar anywhere doesn't require any layout. This replaces Python's estimate-then-calibrate step.
- `SparseItemList` (in `core/paging`) holds the total count, loaded pages and in-flight pages. Unloaded indices render skeleton cards.
- A draggable scrollbar thumb, with a position label (item n / page n) shown while dragging. Fetching is suppressed during the drag and runs on release.
- Covers are decoded at display size (`cacheWidth`/`cacheHeight`). Memory LRU, plus a disk cache keyed by SHA-256 of URL and size (as in `image_manager.py`), plus the network. Requests for cards that scroll off screen are cancelled.
- The target is a steady 60/120 fps on a mid-range Android phone with a 30k-item Codex feed. This is measured with `flutter run --profile`.

### Touch reinterpretation

Both columns of this table are kept, in the same build. The desktop behaviour stays on desktop and the touch behaviour is added for touch.

| Desktop | Touch |
|---|---|
| Hover/right-click mini-detail popover | Long-press → mini-detail bottom sheet (phone) or anchored popover (tablet) |
| Keyboard grid navigation, bulk select with `S`/Space | Long-press enters selection mode, tap toggles, drag-select across cards |
| Card size `Z`, labels `T`, display mode `P` | View options sheet, plus pinch on the grid to change card size |
| Breadcrumbs, tabbed history | Back stack that respects the system back gesture, a title bar showing the feed path, and an optional breadcrumb sheet |
| Facets toolbar | Facets / sort sheet |

## 7. Pillar 2 — Metadata for browsing and presentation

### Behaviour to keep exactly

- **One metadata model** (`ComicMetadata`) fed from two sources:
  - OPDS `Publication` metadata: contributors by role, `belongsTo` series and collections with position, subjects, publisher and imprint, dates, description, page count, language and links.
  - comicbox-style local metadata, flattened as in `flatten_comicbox`: title, series, issue, volume, year and month, publisher, imprint, summary, page count, manga, notes, genre, web (explicit field plus identifier URLs, de-duplicated), and credits for writer, penciller, inker, colorist, letterer, editor and cover artist.
- **Label generation** (`generate_comic_labels`, `subtitle_from_flat`, `get_selective_series_text`):
  - A volume in the range 1900–2100 is shown as the year, `Series (2022) #13`. Any other volume shows as `Series v2 #13`. With no volume, the year is used.
  - Focus is "series" or "title", and decides which label is primary.
  - Series text is only shown when it adds something beyond the title.
- **Clickable metadata.** On detail pages, contributors and subjects that have links open those feeds. `belongsTo` series and collections, and `related` links, appear as ribbons with "See all (n)".
- **Detail views** (catalog and local share one layout):
  - cover with progress overlay
  - title and subtitle
  - progression state
  - expandable description
  - metadata rows
  - actions: Read, Download, Delete local copy, and a local-copy indicator with size
  - fetching of the full publication when the feed entry is only a partial record
- **Local library**:
  - modes: folder, flat grid, grouped
  - group by series, publisher, writer or artist, with an optional "misc" group for one-offs
  - sort by alpha, date or added, ascending or descending
  - card size, and labels on or off
  - read and unread state, and progress bars

### Flutter design

- `core/metadata`: `ComicMetadata`, credit/role normalisation (penciler/penciller, coverArtist/cover_artist and so on, as the current `opds.dart` constants already handle), and the label functions. These are checked against golden outputs from Python.
- Covers cache the same way as feed covers. Local covers are extracted once during scanning and stored.
- `MetadataChips` and `CreditList` widgets are shared by the catalog and library detail views, the mini-detail sheet, and the reader's book-info sheet.

## 8. Pillar 3 — The reader

### Behaviour to keep (from `base_reader.py`, `reader_logic.py`, `spread_offset_notes.md`)

- **Session logic.** Reading order is parsed from the manifest's `readingOrder` (falling back to `spine`). Hrefs are resolved against the base URL, and indices are clamped. Progression maps to a page index as `int(pct × total)`, clamped.
- **Fit modes**: Fit page, Full width, Full height, Original, and Custom (set by zoom). The chosen mode persists.
- **Layouts**: Single, Double (spread) and Continuous vertical. Auto picks Double when the viewport is wider than it is tall, and Single otherwise.
- **Spread pairing**:
  - A first-page-is-cover preference, plus a per-session **offset swap** for files where ads have been stripped. *New in v2:* this is designed in `spread_offset_notes.md` but was never implemented in Python, which always pairs pages 0–1, 2–3 and so on. There is no Python reference to match.
  - Pairing alternates between odd and even depending on those two flags.
  - The navigation step size changes around the cover.
  - The counter reads "3–4 / 24".
- **Reading flow**: left-to-right, right-to-left or continuous. Right-to-left mirrors navigation, panning order and the scrubber direction.
- **Smart pan**, the "typewriter" model, used when the page is larger than the viewport:
  - Going forward pans across in the reading direction first, then down. Going back reverses this.
  - Each step overlaps the previous view by a set percentage.
  - A skip threshold stops it making tiny final steps.
  - Only once the edge is reached does it turn the page.
  - A **turn going back lands at the end corner** of the previous page.
- **Edge bumper and overscroll**:
  - At a page edge, a second push is needed before the page turns.
  - Overscroll stretches with damping, up to a maximum, and snaps back over 250 ms.
  - Pulling past a threshold turns the page.
- **Book boundaries**: going past the first or last page shows the **adjacent book popover** with its cover and title. That book is the previous or next one in the list the reader was opened from, whether a feed or a local folder. Tapping it carries straight on into that book.
- **Zoom**:
  - stepped levels [1.0, 1.5, 2.5, 4.0] for cycling
  - a minimum scale equal to fit-page
  - continuous mode targets 1.5 page heights per screen at minimum zoom
  - high-quality downscaling through cached reduced-size versions of each page (mipmaps)
- **Background modes** (decided: port a smaller set first):
  - v2 first set: **Black, White, Custom, Edge median, Vibe gradient**.
  - The other Python modes can follow later: edge-sampled vibrant, contrast frame, temporal mean, 4-way gradient, clean margin; vibe solid and temporal.
- **De-yellow filter** (auto-contrast with a 1% cutoff) for old scans.
- **Chrome**:
  - title bar, page counter, and a **thumbnail scrubber** that previews pages while scrubbing
  - auto-hiding overlays (on or off)
  - a book-info sheet and a settings menu
- **Progression sync**: OPDS Progression in both the locator and flat formats, with a 1 s debounce and device ID. Local progress is stored in the DB.
- **Prefetch** of nearby pages, a page cache, and continuous mode that only builds the pages near the viewport.

### Desktop behaviour (kept for desktop builds, polished later)

None of this is dropped. It is built as desktop input adapters on top of the same intents (§4), after the touch reader milestone:
- The full keyboard map from the Python help popover. This includes the smart-scroll rule that, at a page edge, a second press is needed before the page turns.
- Mouse: wheel smart scroll, Ctrl+wheel zoom, double-click zoom cycling, drag to pan or turn the page, and click handling that tells a click apart from a drag (the click dead-zone).
- Trackpad: pinch and two-finger pan through Flutter's pointer pan/zoom events, with kinetic momentum and overscroll (the `KineticConstants`/`OverscrollConstants` values). Still to check: how far Flutter's own trackpad support goes on Windows and Linux/Wayland, and therefore whether the Windows trackpad helper and the trackpad wizard are still needed.
- Cursor auto-hide, F/F11 fullscreen, and window-level behaviour.

The physics (kinetic decay, overscroll damping, snap-back) lives in `core/reader` and is shared. Touch fling and trackpad momentum use the same code.

### Touch reinterpretation (the core of v2's reader work)

| Python behaviour (kept on desktop) | Touch design |
|---|---|
| Next/prev via keys, wheel or drag | **Tap zones**: left, centre and right thirds, mirrored for RtL. The centre toggles the chrome. Zone sizes are configurable, and can be shown briefly as an overlay on first use. **Horizontal swipe** with the next page following the finger, so the user can peek and cancel. |
| Smart pan (Space/wheel) | When zoomed or in fit-width, a forward tap does a typewriter pan step (animated) and turns the page only at the end, exactly as in Python. Free panning still works with a drag. |
| Edge bumper + overscroll | When dragging while zoomed, reaching the edge stops the pan, and a further pull shows a damped stretch with a "release to turn" hint. Releasing past the threshold turns the page; otherwise it snaps back. The same constants are used, scaled to device-independent pixels. |
| Ctrl+wheel / pinch zoom | Pinch zoom **anchored at the focal point**, with rubber-banding below fit and above the maximum. Fling with inertia when zoomed. |
| Double-click to cycle zoom | **Double-tap** zooms in on the tapped point using the zoom levels, and a double-tap while zoomed returns to fit. |
| `[`/`]` and boundary popover | Overscroll at the start or end of a book shows the adjacent-book card. Pulling further, or tapping the card, opens that book. |
| Layout auto | **Rotation**: Auto layout switches between single and spread when the device rotates, **keeping the current page**. On phones it defaults to single. |
| Offset swap (`O`) | A spread-offset toggle in the reader sheet, shown only in spread layout. Also a long-press on the counter. |
| Thumbnail slider | A bottom scrubber with a floating thumbnail preview and page number, using haptic ticks on page boundaries where the platform supports them. |
| `F`/F11 fullscreen | Always immersive on mobile, with system bars shown together with the chrome |
| Settings menu `M` | A bottom sheet with sections for layout, fit, flow, background, filters and auto-hide. Changes preview live behind the sheet. |
| Continuous mode | A vertical scroll that only builds pages near the viewport, keeps pinch-zoom, and turns the book at the ends through the boundary card |

Implementation notes:
- Flutter's built-in `InteractiveViewer` isn't used for the reader. Its gesture model can't express edge bumpers, typewriter panning or overscroll-to-turn. Instead there is a custom `ReaderViewport` built on `RawGestureDetector`, with explicit page and transform state. All of its maths lives in `core/reader` and is unit-tested.
- Page images are decoded at the resolution the current zoom needs, and re-decoded at a higher resolution once zooming settles (the equivalent of mipmaps).
- Spreads are rendered as two page widgets side by side, not composited into one bitmap. That way each page loads and filters on its own.

## 9. Build order & milestones

Each milestone ends with its tests passing and a short demo: desktop for logic and layout, a real device for touch.

0. **Groundwork.**
   - Get `v2` building: remove or stub the broken feed browser and fix the 2 failing tests.
   - Set up the `core/` package layout.
   - Write the Python golden-output dump script.
1. **Core logic, no UI.**
   - OPDS models and parsers verified.
   - FeedReconciler ported, with reconciler fixture parity.
   - Main-section heuristic.
   - Sparse paging maths and fetch prioritisation.
   - `ComicMetadata` and label generation.
   - `ReaderSession`, spread pairing and the smart-pan state machine.
2. **Feed browser.** Slivers, sparse grid with skeletons, the three scroll modes, the scrollbar drag, image cache and collapsible sections. *Performance gate: a 30k-item feed on a mid-range Android phone.*
3. **Reader prototype (on device early).**
   - First pass: `ReaderViewport` with tap zones, swipe with peek, pinch and double-tap zoom, panning, the edge bumper, overscroll-to-turn, and the scrubber. Iterate on feel.
   - Then: spreads and offset, continuous mode, background modes, de-yellow, the boundary card and progression sync.
4. **Detail and metadata views.** Catalog and local detail, clickable metadata, ribbons, and the mini-detail sheet.
5. **Library.** Scanner, folder / flat / grouped modes, sorting, grouping and progress.
6. **Everything else.**
   - Feed management and auth (OPDS Authentication documents)
   - Search with history
   - Downloads
   - Settings and the themes (Dark, Light, OLED, Deep Blue, Light Blue)
7. **Cut over (Flutter repo).** Rename `main` to `mothballed-v1`, make `v2` the new `main`, and replace the template README.
8. **Desktop parity.**
   - Keyboard map and keyboard navigation in the browser
   - Mouse and wheel adapters, and trackpad pinch/pan with momentum
   - Context menus and hover, and window behaviour
   - Desktop packaging (MSI/WinGet, deb/APT, AppImage, macOS)

   Check against a feature checklist taken from the PyQt README and help popovers (kept in `docs/port/DESKTOP_PARITY.md`). **When it passes, the PyQt app can be retired.**

Throughout steps 1–6, every feature must at least *work* on desktop, using mouse clicks and basic keys, even before it's polished.

### Trackpad research spike

A standalone spike, done before the reader's desktop work in step 3 and ideally earlier, since it doesn't depend on anything else. Its results decide how the trackpad adapter is designed and whether `windows-trackpad-helper` is still needed.

- **Harness**: a small Flutter app (`tools/trackpad_probe/`) that logs and visualises the raw pointer events: `PointerPanZoomStart/Update/End`, `PointerScrollEvent` (kind, delta, whether the scroll is pixel-precise), `PointerSignalEvent`, and the scale/pan gesture recognisers. It records timestamps and can export a log. It plays the role of the Python `trackpad_diagnostics.py` / `touch_diagnostics.py` scripts.
- **Questions to answer per setup:**
  - Is pinch reported as a pan/zoom event or as Ctrl+wheel?
  - Is two-finger pan reported as a pan/zoom event or as wheel scroll?
  - Does the system supply momentum, or does the app have to synthesise it?
  - Does the end of a gesture arrive reliably?
  - Does two-finger drag to turn the page work?
- **Test matrix** (no Mac available):

  | Machine | OS / session | Trackpads |
  |---|---|---|
  | Modern work laptop | Windows 11 | built-in (Precision), external USB |
  | Same laptop | Linux VM | external USB (passed through to the VM). The built-in pad will likely appear as a plain mouse inside the VM, so its results don't count. |
  | Older laptop | Linux, both Wayland and X11 sessions | built-in, external USB |

- **Output**: a results table appended to this spec, and a decision on the trackpad adapter design.

#### Results so far (2026-12-25)

The harness is built into the app instead of a separate tool: Settings > Debug > Input diagnostics (`lib/ui/screens/input_diagnostics_screen.dart`), with Copy log. Python's own findings are in `~/cc/touchpad_drift_notes.md`, `~/cc/docs/physics_and_logging.md` and `windows-trackpad-helper/README.md`; its setup wizard sorts trackpads into "clean gesture", "native momentum" and "basic emulation".

One trackpad so far: an external USB pad on the main desktop (Ubuntu 26.04).

| | Wayland | X11 (XWayland, `GDK_BACKEND=x11`) |
|---|---|---|
| Pinch | pan/zoom gesture: scale only, pan exactly 0, small rotation, clean end | the same |
| Two-finger pan / swipe | pan/zoom gesture, start and end at lift; both axes (no axis lock); updates ~7 ms apart | **`PointerScrollEvent`, kind mouse**: no start or end, uneven steps (62.9, 78.3, 89.6...), horizontal and vertical |
| Momentum from the system | none: the gesture ends at lift, even mid-flick | none: events stop at lift |
| Mouse wheel | – | 53.0 per notch, one event per notch |
| Python wizard's verdict | clean gesture (momentum on, basic emulation off) | basic emulation (momentum on, basic emulation on) |
| Reader today | works well: pan, pinch, flick glide, swipe turns, continuous scroll | pan (both directions, within the page) and pinch work; no swipe turns, rubber band or glide (Python's basic emulation) |

Answers for this trackpad: pinch is a gesture on both; two-finger pan is a gesture on Wayland but wheel scroll on X11; momentum must be synthesised on both (we do); the gesture's end arrives reliably on Wayland and not at all on X11; two-finger page turns work on Wayland only.

Pinch drift (Python's race, where a pinch's start is read as a scroll and turns a page) does not occur on either: the system reports the pinch as scale from its first event.

**X11, done (2026-12-25):** smooth scroll steps pan the page (`isSmoothScroll` in `pointer_input.dart`, `scrollPan` in the controller), matching Python's basic emulation. **Possible later:** smooth scroll steps (not multiples of the 53-pixel notch) taken as trackpad panning in both directions, and a short pause as the lift. Python, with no lift signal, turned off edge rubber-banding and pull/swipe page turns in this mode (`allow_overscroll` / `can_pull = not basic_emulation`). Since this pad sends nothing after lift, a pause can stand in for the lift, which would keep the full feature set; trackpads that keep sending motion after lift without saying so ("fake momentum") would break that, and fall back to panning only.

**The older laptop's built-in pad** (keylime, Ubuntu 26.04) behaves the same: on Wayland, real gestures (clean pinch; swipes with an end at lift, no system momentum; events in clumps up to 20 ms apart, swipes up to ~10,000 px/s); on X11, pinch is still a gesture and two-finger pan comes as uneven mouse scroll. One X11 step was exactly 53.0, a notch by chance: a notch-sized step within `kSmoothScrollHold` of an uneven one counts as part of the trackpad burst, so a vertical swipe at fit never turns the page. Tested in the reader there: no turns on vertical swipes, smooth zoomed panning.

**The older laptop on Windows 10** (keylime, 200 % display scaling; built there with Flutter 3.44.4 and VS 2022 Build Tools under `C:\src`): no gestures at all, everything is mouse scroll, so likely a non-Precision driver. Pinch comes as vertical notch-sized steps (Ctrl + wheel, which zooms in steps). A two-finger swipe comes as uneven steps while the fingers move (~0.1 s), then the driver's own glide after the lift: steps dropping from ~12 to 0 over ~1.25 s, every 15 ms, with nothing marking the lift (Python's "fake momentum"). Python's wizard there: basic emulation, momentum off; its Windows helper can't read this pad. A wheel notch on Windows is not fixed: Flutter's embedder scrolls "lines to scroll" × 100/3 physical pixels per notch, so in logical pixels it depends on that setting and the screen scale (50 on keylime: 3 lines, 200 %). The app reads the setting from Windows (`readWindowsWheelLines` in `wheel_notch.dart`, via ffi, as the embedder does) and divides by the screen scale. The burst hold is Python's 300 ms, since this driver's glide is slow. Tested there: no turns on swipes at fit, pinch zooms, zoomed panning coasts on the driver's glide, the wheel still steps.

So a trackpad setup wizard isn't needed: the app tells real gestures, smooth scroll and wheel notches apart from the events themselves. Only a pad whose fake glide arrives as real gestures would need a setting; none seen yet.

**The Windows 11 work laptop** (a standalone zip built on keylime, with the C++ runtime DLLs beside the .exe; no install or admin): its built-in Precision trackpad and the external USB pad both send real pan/zoom gestures, with an end at lift and no system momentum (a "scroll inertia cancel" follows each end, which the reader ignores); updates every 15 ms. But during a pinch Windows reports a large pan: every update fitted pan = c × (1 − scale) for one centre c, with no finger movement, because Flutter's embedder takes pan straight from DirectManipulation's transform, which includes the zoom's own movement about the pointer. The reader zooms about the fingers itself, so the page slid away. `ReaderScaleGestureRecognizer` (`windows_pinch.dart`) takes that part back out on Windows before the recogniser sees it (focal point and end velocity both). Tested there: the pinched spot stays under the fingers; pan and swipe turns as before.

**The work laptop's Linux VM** (VMware, Ubuntu 24.04, X11): the VM sees only VMware's virtual mice, not the trackpad, and the pad can't be passed through there. A two-finger swipe arrives as ordinary 53-pixel wheel notches and a pinch doesn't arrive at all, so in a VM the pad is a mouse wheel; nothing for the app to do. A Precision pad on Linux itself is untested (by Python too), but "Precision" is a Windows driver standard: Linux drives such a pad as any multitouch touchpad through libinput, the same path as both pads above, so it should behave like them (gestures on Wayland, smooth scroll on X11).

**macOS: expected to work, untested** (no Mac). From Flutter's macOS embedder (`FlutterViewController.mm` `dispatchGestureEvent` / `dispatchMouseEvent`): two-finger scrolling's began/changed/ended phases become pan/zoom start, update and end; the system's momentum events are skipped (the framework, here our glide, supplies momentum); pinch comes from separate magnify events and feeds only the scale, while the pan comes only from scroll deltas, so Windows' zoom-in-the-pan problem can't arise; a mouse wheel stays a plain scroll event (smooth-scroll detection is off on macOS). Python's Mac double reporting (gesture plus wheel streams) came from Qt; Flutter sends each event down one path. So it should behave like Wayland. Windows needs a Windows build.

## 10. Open questions

1. ~~**CBR / CB7**~~ **Decided (2026-12-20):** CBZ, CBR (RAR4 and RAR5), CB7 and CBT are all read in pure Dart by [`koni_archive`](https://pub.dev/packages/koni_archive) (MIT), behind our own `ComicArchive` interface so a native backend can replace it per platform later. Evaluation on 29 local archives: every page byte-identical to `unrar`/`7z`/`tar`. Speed on an i7-8559U (AOT): stored CBZ/CBR/CBT 1–20 ms a page; compressed RAR 20–90 ms a page (native unrar ~4–5× faster); a solid 50 MB CB7 is decoded whole before its first page (~2.8 s; native 7z 0.7 s), then every page is instant. Consequences: archive work runs off the UI isolate; the reader decodes ahead; CB7 shows progress on first open. Page order and filtering follow comicbox (case-insensitive sort, no natural sort; dot-files and `__MACOSX` skipped; jxl/jpeg/jpg/webp/png/gif). PDF needs a separate renderer and is a later item.
2. ~~**Background modes**~~ **Decided:** a smaller set for now (Black, White, Custom, Edge median, Vibe gradient); see §8.
3. **Manga metadata**: should `manga: yes` (or the OPDS presentation hints) set right-to-left by default? This would be new behaviour, not in Python.
4. ~~**OPDS 1.2**~~ **Decided:** in from the start. The Atom parser (`opds12_parser.py`) is ported into `core/opds/` with parity tests, before the feed browser depends on feeds being OPDS 2 only.
5. **Tablet layout**: master–detail (feed and detail side by side) in landscape, or the phone flow scaled up?
6. **Last page of a paged feed** (`codex_p3`): should the final page of a paged feed with known totals stay a virtualized grid (what the old expected file says), or is "static" correct (what the code does now)? Possibly related to the todo item about Codex's last nav page having more than `itemsPerPage` items.
