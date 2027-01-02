// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get navLibrary => 'Bibliothek';

  @override
  String get navCatalogs => 'Kataloge';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get commonYes => 'Ja';

  @override
  String get commonNo => 'Nein';

  @override
  String get commonDetails => 'Details';

  @override
  String get commonSelect => 'Auswählen';

  @override
  String get commonMarkRead => 'Als gelesen markieren';

  @override
  String get commonMarkUnread => 'Als ungelesen markieren';

  @override
  String get commonExpandAll => 'Alle ausklappen';

  @override
  String get commonCollapseAll => 'Alle einklappen';

  @override
  String get groupAlwaysCollapse => 'In diesem Katalog immer einklappen';

  @override
  String get libraryTitle => 'Bibliothek';

  @override
  String get libraryHelpTitle => 'Bibliothek-Steuerung';

  @override
  String get libraryHelpLayout =>
      'Ansicht wechseln (Ordner, Gruppiert, Raster)';

  @override
  String get libraryHelpBulk => 'Sammelaktion (Löschen)';

  @override
  String get libraryHelpGrouping =>
      'Gruppierung wechseln (Serie, Verlag, Autor, Zeichner)';

  @override
  String get libraryHelpMarkRead => 'Auswahl als gelesen markieren';

  @override
  String get libraryHelpMarkUnread => 'Auswahl als ungelesen markieren';

  @override
  String get libraryHelpEscape =>
      'Auswahl verlassen oder einen Ordner nach oben';

  @override
  String get libraryScan => 'Bibliothek durchsuchen';

  @override
  String get libraryViewPreferences => 'Ansichtsoptionen';

  @override
  String get libraryDeleteSelected => 'Auswahl löschen';

  @override
  String get libraryEmpty => 'Die Bibliothek ist leer';

  @override
  String get libraryEmptyHint =>
      'Auf das Scan-Symbol oben tippen, um den Bibliotheksordner zu durchsuchen.';

  @override
  String libraryEmptyTvHint(String icon) {
    return 'Comics aus den eingerichteten Katalogen herunterladen oder Dateien von einem Handy oder Computer über die Schaltfläche $icon oben senden.';
  }

  @override
  String libraryFolder(String path) {
    return 'Ordner: $path';
  }

  @override
  String get libraryFolderEmpty => 'Dieser Ordner ist leer';

  @override
  String get libraryMarkGroupRead => 'Gruppe als gelesen markieren';

  @override
  String get libraryMarkGroupUnread => 'Gruppe als ungelesen markieren';

  @override
  String get libraryDeleteGroup => 'Gruppe löschen';

  @override
  String get libraryConfirmDeletion => 'Löschen bestätigen';

  @override
  String libraryDeleteGroupMessage(String group) {
    return 'Alle Comics in „$group“ löschen? Die Dateien werden endgültig entfernt.';
  }

  @override
  String libraryLoadError(String error) {
    return 'Fehler beim Laden der Bibliothek: $error';
  }

  @override
  String get libraryScanning => 'Bibliothek wird durchsucht...';

  @override
  String libraryScanProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get libraryDeleteComic => 'Comic löschen';

  @override
  String libraryDeleteComicMessage(String title) {
    return '$title wirklich von der Festplatte und aus der Bibliothek löschen?';
  }

  @override
  String get libraryThisComic => 'diesen Comic';

  @override
  String get libraryShowLabels => 'Beschriftungen anzeigen';

  @override
  String get libraryMiscGrouping => 'Einzelne gruppieren';

  @override
  String get libraryFileMode => 'Dateien';

  @override
  String get libraryGridMode => 'Alle Comics';

  @override
  String get libraryGroupMode => 'Gruppiert';

  @override
  String get libraryViewMode => 'Ansichtsmodus';

  @override
  String get libraryCardSize => 'Kartengröße';

  @override
  String get librarySmallerCards => 'Kleinere Karten (Umschalt+Z)';

  @override
  String get libraryLargerCards => 'Größere Karten (Z)';

  @override
  String get librarySeries => 'Serie';

  @override
  String get libraryPublisher => 'Verlag';

  @override
  String get libraryWriter => 'Autor';

  @override
  String get libraryArtist => 'Zeichner';

  @override
  String get libraryGroupBy => 'Gruppieren nach';

  @override
  String get libraryTitleLabel => 'Titel';

  @override
  String get libraryLabelFocus => 'Beschriftung zeigt';

  @override
  String get catalogLabelAsSent => 'Titel des Servers';

  @override
  String get librarySortAlpha => 'A-Z';

  @override
  String get libraryDateAdded => 'Hinzugefügt am';

  @override
  String get libraryPublicationDate => 'Erscheinungsdatum';

  @override
  String get libraryLastRead => 'Zuletzt gelesen';

  @override
  String get librarySortBy => 'Sortieren nach';

  @override
  String get libraryAscending => 'Aufsteigend';

  @override
  String get libraryDescending => 'Absteigend';

  @override
  String get librarySortDirection => 'Sortierrichtung';

  @override
  String get libraryBulkDelete => 'Sammellöschung bestätigen';

  @override
  String libraryBulkDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Comics wirklich endgültig löschen?',
      one: '1 Comic wirklich endgültig löschen?',
    );
    return '$_temp0\nDies kann nicht rückgängig gemacht werden; die Dateien werden von der Festplatte gelöscht.';
  }

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonEdit => 'Bearbeiten';

  @override
  String get keyArrows => 'Pfeiltasten';

  @override
  String get catalogsTitle => 'Kataloge';

  @override
  String get catalogsHelpTitle => 'Katalogauswahl-Steuerung';

  @override
  String get catalogsHelpSection => 'FEED-LISTE';

  @override
  String get catalogsHelpNavigate => 'Zwischen Katalogen wechseln';

  @override
  String get catalogsHelpOpen => 'Ausgewählten Katalog öffnen';

  @override
  String get catalogsHelpAdd => 'Neuen OPDS-Katalog hinzufügen';

  @override
  String get catalogsAdd => 'Katalog hinzufügen';

  @override
  String get catalogsEmpty => 'Noch keine Kataloge hinzugefügt.';

  @override
  String get catalogsEmptyHint =>
      'Auf + tippen, um einen neuen OPDS-Katalog hinzuzufügen.';

  @override
  String catalogsEmptyTvHint(String icon) {
    return 'Einen Katalog von einem Handy oder Computer über die Schaltfläche $icon oben hinzufügen.';
  }

  @override
  String catalogsLoadError(String error) {
    return 'Fehler beim Laden der Kataloge: $error';
  }

  @override
  String get catalogMenuTooltip => 'Katalogoptionen';

  @override
  String get catalogAddTitle => 'Neuen Katalog hinzufügen';

  @override
  String get catalogEditTitle => 'Katalog bearbeiten';

  @override
  String get catalogConnection => 'Verbindung';

  @override
  String get catalogName => 'Name';

  @override
  String get catalogNameRequired => 'Bitte einen Namen eingeben';

  @override
  String get catalogUrl => 'URL';

  @override
  String get catalogUrlRequired => 'Bitte eine URL eingeben';

  @override
  String get catalogUrlInvalid => 'Bitte eine gültige URL eingeben';

  @override
  String get catalogAuthentication => 'Authentifizierung';

  @override
  String get catalogAuthNone => 'Keine';

  @override
  String get catalogAuthBasic => 'Benutzername / Passwort';

  @override
  String get catalogAuthBearer => 'Bearer-Token';

  @override
  String get catalogAuthApiKey => 'API-Schlüssel';

  @override
  String get catalogUsername => 'Benutzername';

  @override
  String get catalogPassword => 'Passwort';

  @override
  String get catalogToken => 'Token';

  @override
  String get catalogVerifySsl => 'SSL-Zertifikate prüfen';

  @override
  String get catalogVerifySslHint =>
      'Deaktivieren, wenn der Server ein selbstsigniertes oder ungültiges Zertifikat verwendet.';

  @override
  String get catalogCustomHeaders => 'Eigene Header';

  @override
  String get catalogCustomHeadersHint =>
      'Header-Name: Wert (einer pro Zeile)\nz. B. User-Agent: Foliate/3.3.0';

  @override
  String get catalogTesting => 'Wird getestet...';

  @override
  String get catalogTestConnection => 'Verbindung testen';

  @override
  String get catalogBrowsing => 'Durchsuchen';

  @override
  String get catalogPagingStyle => 'Seitenaufteilung';

  @override
  String get catalogPagingScrolled => 'Fortlaufend / Scrollen';

  @override
  String get catalogPagingPaged => 'Seitenweise';

  @override
  String get catalogSkipDetail => 'Detailseite überspringen';

  @override
  String get catalogSave => 'Katalog speichern';

  @override
  String get catalogDeleteTitle => 'Katalog löschen';

  @override
  String catalogDeleteMessage(String name) {
    return 'Katalog „$name“ wirklich löschen?';
  }

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get commonRefresh => 'Aktualisieren';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente',
      one: '1 Element',
    );
    return '$_temp0';
  }

  @override
  String get browserHelpTitle => 'Browser-Steuerung';

  @override
  String get browserHelpLayout => 'Ansicht / Seitenaufteilung wechseln';

  @override
  String get browserHelpBulk => 'Sammelaktion (Herunterladen)';

  @override
  String browserPosition(int item, int total, int page) {
    return 'Element $item von $total · Seite $page';
  }

  @override
  String get browserFilterSort => 'Filtern und sortieren';

  @override
  String get browserViewOptions => 'Ansichtsoptionen';

  @override
  String get browserLoadError => 'Katalogseite konnte nicht geladen werden';

  @override
  String get browserNoDownloads => 'Keine Downloads verfügbar';

  @override
  String get browserNoDownloadsMessage =>
      'Keines der ausgewählten Elemente hat Download-Links.';

  @override
  String get browserBulkDownload => 'Sammeldownload bestätigen';

  @override
  String browserBulkDownloadMessage(String items) {
    return '$items wirklich herunterladen?';
  }

  @override
  String pagingLoadingOf(int page, int total) {
    return 'Seite $page (von $total)';
  }

  @override
  String pagingLoading(int page) {
    return 'Seite $page wird geladen…';
  }

  @override
  String pagingPageOf(int page, int total) {
    return 'Seite $page von $total';
  }

  @override
  String pagingPage(int page) {
    return 'Seite $page';
  }

  @override
  String get pagingFirst => 'Erste Seite';

  @override
  String get pagingPrevious => 'Vorherige Seite';

  @override
  String get pagingNext => 'Nächste Seite';

  @override
  String get pagingLast => 'Letzte Seite';

  @override
  String get feedBrowseTab => 'Durchsuchen';

  @override
  String get feedSearchTab => 'Suche';

  @override
  String get feedCloseTabs => 'Suche schließen';

  @override
  String get feedControlsHelpSection => 'FEED-STEUERUNG';

  @override
  String get feedControlsHelpBrowse => 'Zum Tab Durchsuchen wechseln';

  @override
  String get feedControlsHelpSearch => 'Zum Tab Suche wechseln';

  @override
  String get viewCardSize => 'Kartengröße';

  @override
  String get viewDisplay => 'Darstellung';

  @override
  String get viewScrolled => 'Scrollen';

  @override
  String get viewPaged => 'Seitenweise';

  @override
  String get viewShowLabels => 'Beschriftungen anzeigen';

  @override
  String get viewShowPathBar => 'Pfadleiste anzeigen';

  @override
  String get crumbHome => 'Start';

  @override
  String get crumbBackHome => 'Zurück zur Katalog-Startseite';

  @override
  String get crumbJumpStart => 'Zurück zum Anfang';

  @override
  String get selectMode => 'Auswahlmodus';

  @override
  String get searchPageTitle => 'Katalog durchsuchen';

  @override
  String get searchHint => 'Suchbegriff eingeben...';

  @override
  String get searchButton => 'Suchen';

  @override
  String get searchHistory => '🕒 Verlauf';

  @override
  String get searchFavorites => '⭐ Favoriten';

  @override
  String get searchClearHistory => 'Verlauf löschen';

  @override
  String get searchUnsupported => 'Dieser Katalog unterstützt keine Suche.';

  @override
  String get searchPin => 'Zu Favoriten hinzufügen';

  @override
  String get commonRemove => 'Entfernen';

  @override
  String get searchHelpTitle => 'Such-Übersicht';

  @override
  String get searchHelpSection => 'SUCH-ÜBERSICHT';

  @override
  String get searchHelpFocus => 'Suchfeld fokussieren';

  @override
  String get searchHelpSearch => 'Mit Auswahl suchen';

  @override
  String get searchHelpDown => 'Vom Suchfeld zur Liste';

  @override
  String get searchHelpUp => 'Von der Liste zurück zum Suchfeld';

  @override
  String get searchHelpSwitch => 'Zwischen Verlauf und Favoriten wechseln';

  @override
  String get searchHelpDelete => 'Ausgewähltes Element löschen';

  @override
  String get searchHelpPin => 'Zu Favoriten hinzufügen (nur Verlauf)';

  @override
  String get keyDown => 'Runter';

  @override
  String get keyUp => 'Hoch';

  @override
  String get keyLeftRight => 'Links / Rechts';

  @override
  String get detailUnknownBook => 'Unbekanntes Buch';

  @override
  String get detailReadLibraryCopy => 'Bibliotheksexemplar lesen';

  @override
  String detailNote(String notes) {
    return 'Hinweis: $notes';
  }

  @override
  String get detailStreamingUnavailable => 'Seiten-Streaming nicht verfügbar';

  @override
  String get detailHelpTitleLibrary => 'Steuerung der Bibliotheksdetails';

  @override
  String get detailHelpTitleCatalog => 'Steuerung der Comic-Details';

  @override
  String get detailHelpSection => 'DETAIL-STEUERUNG';

  @override
  String get detailHelpRead => 'Diesen Comic lesen';

  @override
  String get detailHelpDownload => 'Diesen Comic herunterladen';

  @override
  String get detailHelpScroll => 'Details scrollen';

  @override
  String get detailHelpPage =>
      'Um eine Seite, zum Anfang oder zum Ende scrollen';

  @override
  String get detailHelpBack => 'Zurück';

  @override
  String get keyPaging => 'Bild↑ / Bild↓ / Pos1 / Ende';

  @override
  String detailFinished(int total) {
    return 'Fertig: $total Seiten gelesen';
  }

  @override
  String detailPageOfPercent(int current, int total, int percent) {
    return 'Seite $current von $total ($percent %)';
  }

  @override
  String detailPageOf(int current, int total) {
    return 'Seite $current von $total';
  }

  @override
  String detailPages(int total) {
    return '$total Seiten';
  }

  @override
  String detailProgress(int percent) {
    return 'Fortschritt: $percent %';
  }

  @override
  String get detailShowLess => 'Weniger anzeigen';

  @override
  String get detailShowMore => 'Mehr anzeigen';

  @override
  String get detailReadNow => 'Jetzt lesen';

  @override
  String get detailReadAgain => 'Erneut lesen';

  @override
  String get detailResume => 'Fortsetzen';

  @override
  String get detailDownload => 'Herunterladen';

  @override
  String get detailBookDetails => 'Buchdetails';

  @override
  String get detailRelated => 'Ähnliches';

  @override
  String get detailPending => 'Ausstehend...';

  @override
  String get detailDownloading => 'Wird heruntergeladen...';

  @override
  String get detailDownloaded => 'Heruntergeladen';

  @override
  String detailFailed(String error) {
    return 'Fehlgeschlagen: $error';
  }

  @override
  String get detailUnknownError => 'Unbekannter Fehler';

  @override
  String get detailRetryDownload => 'Download erneut versuchen';

  @override
  String get detailFilePath => 'Dateipfad';

  @override
  String get detailGenre => 'Genre';

  @override
  String get detailSubjects => 'Themen';

  @override
  String get detailLinks => 'Links';

  @override
  String labelColon(String label) {
    return '$label:';
  }

  @override
  String get roleWriter => 'Autor';

  @override
  String get roleAuthor => 'Verfasser';

  @override
  String get roleArtist => 'Zeichner';

  @override
  String get rolePenciller => 'Bleistiftzeichner';

  @override
  String get roleInker => 'Tuscher';

  @override
  String get roleColorist => 'Kolorist';

  @override
  String get roleLetterer => 'Letterer';

  @override
  String get roleCoverArtist => 'Covergestalter';

  @override
  String get roleEditor => 'Redakteur';

  @override
  String get roleContributor => 'Mitwirkende';

  @override
  String get seeAll => 'Mehr';

  @override
  String seeAllCount(int total) {
    return 'Mehr ($total)';
  }

  @override
  String sizeBytes(String size) {
    return '$size B';
  }

  @override
  String sizeKB(String size) {
    return '$size KB';
  }

  @override
  String sizeMB(String size) {
    return '$size MB';
  }

  @override
  String sizeGB(String size) {
    return '$size GB';
  }

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten',
      one: '1 Seite',
    );
    return '$_temp0';
  }

  @override
  String openInBrowser(String url) {
    return 'Im Browser öffnen: $url';
  }

  @override
  String get commonRead => 'Lesen';

  @override
  String get readerResetZoom => 'Zoom beim Umblättern zurücksetzen';

  @override
  String get readerPageNumber => 'Seitenzahl beim Umblättern anzeigen';

  @override
  String get readerTapTurn => 'Umblättern durch Tippen';

  @override
  String get readerSwipeTurn => 'Umblättern durch Wischen';

  @override
  String get readerTapZone => 'Breite der Tippzone';

  @override
  String get readerLastPage => 'Letzte Seite';

  @override
  String get readerFirstPage => 'Erste Seite';

  @override
  String get readerChooseBackground => 'Hintergrundfarbe wählen';

  @override
  String get readerOffsetSwapped => 'Doppelseiten-Versatz getauscht';

  @override
  String get readerOffsetReset => 'Doppelseiten-Versatz zurückgesetzt';

  @override
  String get commonBack => 'Zurück';

  @override
  String get readerOpening => 'Wird geöffnet…';

  @override
  String get readerSettings => 'Leser-Einstellungen';

  @override
  String get readerEnterFullScreen => 'Vollbild';

  @override
  String get readerExitFullScreen => 'Vollbild beenden';

  @override
  String get readerExit => 'Leser schließen';

  @override
  String get readerShowHelp => 'Hilfe anzeigen';

  @override
  String get readerPageQuality => 'Seitenqualität';

  @override
  String get readerQualityFast => 'Schnell';

  @override
  String get readerQualitySmooth => 'Weich';

  @override
  String get readerPageScaling => 'Seitenanpassung';

  @override
  String get readerFitPage => 'An Fenster anpassen';

  @override
  String get readerFitWidth => 'Volle Breite';

  @override
  String get readerFitHeight => 'Volle Höhe';

  @override
  String get readerFitOriginal => 'Originalgröße';

  @override
  String get readerFitCustom => 'Eigener Zoom';

  @override
  String get readerDisplayMode => 'Seitenlayout';

  @override
  String get readerLayoutSingle => 'Einzelseite';

  @override
  String get readerLayoutSpread => 'Doppelseite';

  @override
  String get readerLayoutAuto => 'Automatisches Layout';

  @override
  String get readerFirstPageCover => 'Erste Seite ist das Cover';

  @override
  String get readerSwapOffset => 'Doppelseiten-Versatz tauschen';

  @override
  String get readerReadingFlow => 'Leserichtung';

  @override
  String get readerLtr => 'Von links nach rechts';

  @override
  String get readerRtl => 'Von rechts nach links';

  @override
  String get readerContinuous => 'Fortlaufend vertikal';

  @override
  String get readerTurnSlide => 'Schieben';

  @override
  String get readerTurnImmediate => 'Sofort';

  @override
  String get readerTurnDisabled => 'Aus';

  @override
  String get readerBackground => 'Hintergrundfarbe';

  @override
  String get readerBgBlack => 'Schwarz';

  @override
  String get readerBgWhite => 'Weiß';

  @override
  String get readerBgCustom => 'Eigene Farbe...';

  @override
  String get readerBgMedian => 'Abtastung: Rand-Median';

  @override
  String get readerBgVibrant => 'Abtastung: Rand kräftig';

  @override
  String get readerBgContrast => 'Abtastung: Rand-Kontrastrahmen';

  @override
  String get readerBgSmooth => 'Abtastung: Rand-Zeitmittel';

  @override
  String get readerBgGradient => 'Abtastung: 4-Wege-Randverlauf';

  @override
  String get readerBgClean => 'Abtastung: sauberer Rand';

  @override
  String get readerBgVibe => 'Abtastung: Stimmung einfarbig';

  @override
  String get readerBgVibeGradient => 'Abtastung: Stimmung als Verlauf';

  @override
  String get readerBgTemporalVibe => 'Abtastung: Stimmung über Zeit';

  @override
  String get readerDeYellow => 'Auto-Kontrast (Vergilbung entfernen)';

  @override
  String get readerExitTooltip => 'Leser schließen';

  @override
  String readerPagePlaceholder(int page) {
    return 'Seite\n$page';
  }

  @override
  String get readerHelpTitle => 'Leser-Steuerung';

  @override
  String get readerHelpNavigation => 'NAVIGATION';

  @override
  String get readerHelpPanTurn => 'Verschieben oder umblättern (LnR/RnL)';

  @override
  String get readerHelpPanNextPrev => 'Verschieben oder nächste / vorige Seite';

  @override
  String get readerHelpStepPan =>
      'Schrittweise verschieben oder nächste / vorige Seite';

  @override
  String get readerHelpOverlays => 'Bedienelemente ein-/ausblenden';

  @override
  String get readerHelpInfo => 'Buchinformationen anzeigen';

  @override
  String get readerHelpMenu => 'Leser-Einstellungen anzeigen';

  @override
  String get readerHelpFirstLast => 'Erste / letzte Seite';

  @override
  String get readerHelpPrevNextBook =>
      'Voriges / nächstes Buch (je nach Leserichtung)';

  @override
  String get readerHelpSwipe => 'Umblättern (2 Finger oder Ziehen)';

  @override
  String get readerHelpFullscreen => 'Vollbild umschalten';

  @override
  String get readerHelpZoomPan => 'ZOOM & VERSCHIEBEN';

  @override
  String get readerHelpDynamicZoom => 'Dynamischer Zoom';

  @override
  String get readerHelpPinch => 'Dynamischer Zoom per Trackpad';

  @override
  String get readerHelpStepZoom => 'Schrittweiser Zoom';

  @override
  String get readerHelpResetZoom => 'Zoom zurücksetzen (Seite einpassen)';

  @override
  String get readerHelpCycleZoom => 'Zoomstufen durchschalten';

  @override
  String get readerHelpDragPan => 'Bei Zoom verschieben (Maus/2 Finger)';

  @override
  String get readerHelpFlowLayout => 'LESERICHTUNG & LAYOUT';

  @override
  String get readerHelpCycleFlow =>
      'Leserichtung wechseln (LnR > RnL > Fortl.)';

  @override
  String get readerHelpCycleDisplay =>
      'Layout wechseln (Einzel > Doppel > Auto)';

  @override
  String get readerHelpSwapOffset => 'Doppelseiten-Versatz tauschen';

  @override
  String get readerHelpCycleFit =>
      'Anpassung wechseln (Einpassen > Breite > Höhe > 1:1)';

  @override
  String get readerHelpSmartScroll => 'INTELLIGENTES SCROLLEN';

  @override
  String get readerHelpFlowPan =>
      'In Leserichtung verschieben, dann umblättern';

  @override
  String get readerHelpOppositePan =>
      'Gegen die Leserichtung verschieben, dann umblättern';

  @override
  String get readerHelpBumper => 'Am Rand ist ein zweiter Druck nötig';

  @override
  String get keyLeftRightArrows => 'Links / Rechts';

  @override
  String get keyUpDown => 'Hoch / Runter';

  @override
  String get keyEnterReturn => 'Eingabe';

  @override
  String get keySwipeDrag => 'Wischen / Ziehen';

  @override
  String get keyCtrlWheel => 'Strg + Mausrad';

  @override
  String get keyPinch => 'Zusammenziehen';

  @override
  String get keyDoubleClick => 'Doppelklick';

  @override
  String get keyDrag => 'Ziehen';

  @override
  String get keySpaceWheelDown => 'Leertaste / Rad runter';

  @override
  String get keyShiftSpaceUp => 'Umschalt+Leertaste / Hoch';

  @override
  String get keyPageEdge => 'Seitenrand';

  @override
  String get readerNextComic => 'Nächster Comic';

  @override
  String get readerPreviousComic => 'Voriger Comic';

  @override
  String get readerNoCover => 'Kein Cover';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsThemeMode => 'Design';

  @override
  String get settingsUiScale => 'Oberflächengröße';

  @override
  String get settingsSmaller => 'Kleiner (Strg + -)';

  @override
  String get settingsLarger => 'Größer (Strg + +)';

  @override
  String get settingsInterfaceMode => 'Oberfläche';

  @override
  String get keepModeTitle => 'Diese Oberfläche behalten?';

  @override
  String keepModeMessage(int seconds) {
    return 'Zurück zu TV in $seconds s.';
  }

  @override
  String get keepModeSwitchBack => 'Zurück';

  @override
  String get keepModeKeep => 'Behalten';

  @override
  String settingsModeAutomatic(String mode) {
    return 'Automatisch ($mode)';
  }

  @override
  String get modeDesktop => 'Desktop';

  @override
  String get modeTouch => 'Touch';

  @override
  String get modeTv => 'TV';

  @override
  String get settingsUiSounds => 'Oberflächenklänge';

  @override
  String get soundOff => 'Aus';

  @override
  String get soundImperceptible => 'Kaum hörbar';

  @override
  String get soundQuiet => 'Leise';

  @override
  String get soundNormal => 'Normal';

  @override
  String get settingsLibraryFolder => 'Bibliotheksordner';

  @override
  String get settingsAllowNonComics =>
      'Downloads anderer Formate erlauben (z. B. EPUB/MOBI)';

  @override
  String get settingsDebug => 'Debug';

  @override
  String get settingsAdvanced => 'Erweitert';

  @override
  String get settingsAlwaysCollapseMenu =>
      '„Immer einklappen“ in Gruppenmenüs von Katalogen anzeigen';

  @override
  String get settingsDebugZoom => 'Zoomstufe im Leser anzeigen';

  @override
  String get settingsDebugBar => 'Debug-Leiste auf Katalogseiten anzeigen';

  @override
  String get settingsDebugLog => 'Aktuelles Protokoll anzeigen';

  @override
  String get settingsInputDiagnostics => 'Eingabe-Diagnose…';

  @override
  String get settingsMaintenance => 'Wartung';

  @override
  String get settingsMaintenanceHint =>
      'Wartungsaufgaben, um Platz freizugeben oder die Datenbank zu reparieren:';

  @override
  String get settingsClearImageCache => 'Bild-Cache leeren';

  @override
  String get settingsImageCacheCleared => 'Bild-Cache geleert!';

  @override
  String get settingsClearDataCache => 'Daten-Cache leeren';

  @override
  String get settingsDataCacheCleared => 'Daten-Cache geleert!';

  @override
  String get settingsWipeLibrary => 'Bibliotheks-DB zurücksetzen';

  @override
  String get settingsWipeLibraryMessage =>
      'Die lokale Bibliotheksdatenbank wirklich zurücksetzen?\n\nACHTUNG: Der gesamte Lesefortschritt lokaler Comics wird endgültig gelöscht. Die Datenbank wird beim nächsten Öffnen der Bibliothek automatisch neu aufgebaut.';

  @override
  String get settingsWipe => 'Zurücksetzen';

  @override
  String get settingsLibraryWiped =>
      'Die lokale Bibliotheksdatenbank wurde geleert.';

  @override
  String get settingsAbout => 'Über';

  @override
  String get settingsAppDescription =>
      'Comic-Browser, -Streamer, -Downloader und -Leser für OPDS-Kataloge';

  @override
  String get settingsProjectHome => 'Projektseite auf GitHub';

  @override
  String get settingsLicenses => 'Open-Source-Lizenzen';

  @override
  String get themeLight => 'Klassisch hell';

  @override
  String get themeDark => 'Klassisch dunkel';

  @override
  String get themeOled => 'Schwarz';

  @override
  String get themeBlue => 'Blau dunkel';

  @override
  String get themeLightBlue => 'Blau hell';

  @override
  String get folderChange => 'Ordner ändern...';

  @override
  String get folderWhere => 'Wo ist sie?';

  @override
  String get folderFilesBefore =>
      'Die Bibliothek liegt in der App Dateien unter';

  @override
  String get folderFilesLocation =>
      'Auf meinem iPad (oder iPhone) › ComicCatcher';

  @override
  String get folderFilesAfter =>
      'Heruntergeladene Comics werden dort gespeichert; eigene lassen sich mit der App Dateien hineinkopieren.';

  @override
  String get commonOk => 'OK';

  @override
  String get commonSave => 'Speichern';

  @override
  String folderUpdated(String name) {
    return 'Bibliotheksordner geändert: $name';
  }

  @override
  String get folderChoose => 'Ordner wählen...';

  @override
  String get folderChooseHint =>
      'Die Bibliothek liegt im privaten Speicher der App, auf den andere Apps nicht zugreifen können. Wählen Sie einen Ordner, aus dem die Comics gelesen werden; auch Downloads landen dort.';

  @override
  String get storageTitle => 'Comics im App-Speicher';

  @override
  String storageComics(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Comics',
      one: '1 Comic',
    );
    return '$_temp0 ($size)';
  }

  @override
  String storageMessage(int count, String comics, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$comics liegen im privaten Speicher der App, auf den andere Apps nicht zugreifen können und der beim Deinstallieren gelöscht wird.\n\nNach $folder verschieben?',
      one:
          '$comics liegt im privaten Speicher der App, auf den andere Apps nicht zugreifen können und der beim Deinstallieren gelöscht wird.\n\nNach $folder verschieben?',
    );
    return '$_temp0';
  }

  @override
  String get storageMove => 'Verschieben';

  @override
  String get storageLeave => 'Belassen';

  @override
  String storageMoving(int done, int total) {
    return 'Verschiebe $done von $total...';
  }

  @override
  String get storageDeleting => 'Wird gelöscht...';

  @override
  String storageMoved(String comics, String folder) {
    return '$comics nach $folder verschoben';
  }

  @override
  String storageDeleted(String comics) {
    return '$comics gelöscht';
  }

  @override
  String storageStopped(int done, int total, String error) {
    return 'Abgebrochen nach $done von $total: $error';
  }

  @override
  String storageLeft(int count, String size) {
    return 'Im App-Speicher verbliebene Comics: $count ($size)';
  }

  @override
  String get storageMoveOrDelete => 'Verschieben oder löschen...';

  @override
  String get colorSelect => 'Farbe wählen';

  @override
  String get colorHex => 'Hex';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String get downloadsClearCompleted => 'Abgeschlossene entfernen';

  @override
  String get downloadsNone => 'Keine aktiven Downloads';

  @override
  String get downloadsCancel => 'Download abbrechen';

  @override
  String get downloadsRemove => 'Aus der Liste entfernen';

  @override
  String get tvSetupTitle => 'Von einem anderen Gerät einrichten';

  @override
  String get tvSetupHowTo =>
      'Auf einem Handy oder Computer im selben Netzwerk den Code scannen oder öffnen:';

  @override
  String get tvSetupNoNetwork =>
      'Dieses Gerät ist mit keinem Netzwerk verbunden.';

  @override
  String get tvSetupStarting => 'Wird gestartet…';

  @override
  String get tvSetupAccept => 'Annehmen';

  @override
  String get tvSetupReject => 'Ablehnen';

  @override
  String tvSetupAdd(String name, String url) {
    return 'Katalog „$name“ ($url) hinzufügen?';
  }

  @override
  String tvSetupSave(String name) {
    return 'Änderungen an „$name“ speichern?';
  }

  @override
  String tvSetupSaveRenamed(String name, String newName) {
    return 'Änderungen an „$name“ speichern (umbenannt in „$newName“)?';
  }

  @override
  String tvSetupDelete(String name) {
    return 'Katalog „$name“ löschen?';
  }

  @override
  String get connectionSuccess => 'ERFOLGREICH';

  @override
  String get connectionFailed => 'VERBINDUNG FEHLGESCHLAGEN';

  @override
  String get headerMore => 'Mehr';

  @override
  String get helpDefaultTitle => 'Steuerung';

  @override
  String get helpGlobalNavigation => 'ALLGEMEINE NAVIGATION';

  @override
  String get helpJumpCatalogs => 'Zur Katalogliste';

  @override
  String get helpJumpLibrary => 'Zur Bibliothek';

  @override
  String get helpAdjustScale => 'Oberflächengröße anpassen';

  @override
  String get helpResetScale => 'Oberflächengröße zurücksetzen';

  @override
  String get helpFullscreen => 'Vollbild umschalten';

  @override
  String get helpRefresh => 'Aktuelle Ansicht aktualisieren';

  @override
  String get helpQuit => 'Anwendung beenden';

  @override
  String get helpHelp => 'HILFE';

  @override
  String get helpToggle => 'Diese Hilfe ein-/ausblenden';

  @override
  String get helpClose =>
      'Zum Schließen irgendwo klicken oder eine Taste drücken';

  @override
  String get helpKeyboardCursor => 'TASTATUR-CURSOR';

  @override
  String get helpCursorMove =>
      'Cursor aktivieren und zwischen sichtbaren Karten wechseln';

  @override
  String get helpCursorOpen => 'Ausgewählte Karte öffnen';

  @override
  String get helpCursorMenu => 'Menü der ausgewählten Karte öffnen';

  @override
  String get helpCursorSelect => 'Karte zur Auswahl hinzufügen / entfernen';

  @override
  String get helpCursorExit => 'Cursor beenden';

  @override
  String get helpViewControls => 'ANSICHTS-STEUERUNG';

  @override
  String get helpToggleLabels => 'Beschriftungen ein-/ausblenden';

  @override
  String get helpCardSize => 'Größere / kleinere Karten';

  @override
  String get helpSelectMode => 'Mehrfachauswahl ein-/ausschalten';

  @override
  String get helpToggleSections => 'Alle Abschnitte aus-/einklappen';

  @override
  String get helpToggleSection => 'Aktiven Abschnitt aus-/einklappen';

  @override
  String get helpFollowLink => 'Abschnitts-Link öffnen (z. B. Alle anzeigen)';

  @override
  String get keyCtrlArrows => 'Strg + Pfeiltasten';

  @override
  String get keyMenu => 'Menü / Umschalt+F10';

  @override
  String get keySpace => 'Leertaste';

  @override
  String get keyEscMouseOther => 'Esc / Maus / andere Taste';

  @override
  String get cardLoading => 'Wird geladen';

  @override
  String get connectionGotIt => 'Verstanden';

  @override
  String downloadStarted(String title) {
    return 'Download von „$title“ gestartet';
  }

  @override
  String get libraryMiscGroup => 'Sonstiges';

  @override
  String libraryMiscGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sonstige',
    );
    return '$_temp0';
  }

  @override
  String setupPageApp(String device) {
    return 'ComicCatcher auf $device';
  }

  @override
  String get setupPageCatalogs => 'Kataloge';

  @override
  String get setupPageNone => 'Noch keine.';

  @override
  String get setupPageAdd => 'Katalog hinzufügen';

  @override
  String setupPageAsksChange(String app) {
    return '$app fragt vor jeder Änderung nach.';
  }

  @override
  String setupPageEditTitle(String name) {
    return '$name bearbeiten';
  }

  @override
  String get setupPageName => 'Name';

  @override
  String get setupPageAddress => 'Adresse (URL)';

  @override
  String get setupPageMethod => 'Verfahren';

  @override
  String get setupPageAuthNone => 'Keine';

  @override
  String get setupPageAuthBasic => 'Benutzername und Passwort';

  @override
  String get setupPageAuthToken => 'Token';

  @override
  String get setupPageAuthApiKey => 'API-Schlüssel';

  @override
  String get setupPageUsername => 'Benutzername';

  @override
  String get setupPagePassword => 'Passwort';

  @override
  String get setupPageUnchanged => '(unverändert)';

  @override
  String get setupPageVerify => 'Zertifikat des Servers prüfen';

  @override
  String get setupPageSkip => 'Detailseite überspringen';

  @override
  String get setupPagePaging => 'Seitenaufteilung';

  @override
  String get setupPageScrolled => 'Scrollen';

  @override
  String get setupPagePaged => 'Seitenweise';

  @override
  String get setupPageHeaders => 'Eigene Header (je Zeile ein „Name: Wert“)';

  @override
  String get setupPageSend => 'An ComicCatcher senden';

  @override
  String setupPageAsksSave(String app) {
    return '$app fragt vor dem Speichern nach.';
  }

  @override
  String get setupPageBack => 'Zurück zur Liste';

  @override
  String get setupPageDone => 'Erledigt';

  @override
  String get setupPageNotDone => 'Nicht erledigt';

  @override
  String get setupPageNeedsNameUrl =>
      'Ein Katalog braucht einen Namen und eine Adresse.';

  @override
  String setupPageDeclined(String app) {
    return 'Nicht gespeichert: Die Änderung wurde in $app abgelehnt.';
  }

  @override
  String setupPageSaved(String name) {
    return 'Gespeichert: „$name“.';
  }

  @override
  String setupPageDeleted(String name) {
    return 'Gelöscht: „$name“.';
  }

  @override
  String get feedFallbackPage => 'Feed';

  @override
  String get feedFallbackBrowse => 'Durchsuchen';

  @override
  String get feedFallbackPublications => 'Publikationen';

  @override
  String get feedFallbackGroup => 'Gruppe';

  @override
  String get feedFallbackUp => 'Nach oben';

  @override
  String get feedFallbackUntitled => 'Ohne Titel';

  @override
  String get feedFallbackUnknown => 'Unbekannt';

  @override
  String get libraryNoSeries => 'Einzelband';

  @override
  String get libraryUnknownPublisher => 'Unbekannter Verlag';

  @override
  String get libraryUnknownWriter => 'Unbekannter Autor';

  @override
  String get libraryUnknownArtist => 'Unbekannter Zeichner';

  @override
  String get libraryUnknownComic => 'Unbekannter Comic';

  @override
  String get libraryScanStarting => 'Scan wird gestartet...';

  @override
  String get libraryScanDiscovering => 'Dateien werden gesucht...';

  @override
  String libraryScanUpdated(int current, int total) {
    return '$current/$total aktualisiert...';
  }

  @override
  String settingsBuild(String commit) {
    return 'Build $commit';
  }

  @override
  String get settingsDevelopmentBuild => 'Entwicklungs-Build';

  @override
  String connectionConnected(String url, int status) {
    return 'Erfolgreich mit $url verbunden.\nStatuscode: $status';
  }

  @override
  String connectionStatus(int status) {
    return 'Der Server antwortete mit Status $status';
  }

  @override
  String connectionError(String detail) {
    return 'Fehler: $detail';
  }

  @override
  String get connectionCloudflare =>
      'Dieser Server ist durch eine Cloudflare-Browserprüfung geschützt, die OPDS-Apps nicht bestehen können.';

  @override
  String get storageAppPrivate => 'App-Speicher (privat)';

  @override
  String get storageAppInFiles => 'App-Speicher (in Dateien)';

  @override
  String get libraryViewGrid => 'Alle Comics';

  @override
  String get libraryViewBySeries => 'Nach Serie gruppiert';

  @override
  String get libraryViewByPublisher => 'Nach Verlag gruppiert';

  @override
  String get libraryViewByWriter => 'Nach Autor gruppiert';

  @override
  String get libraryViewByArtist => 'Nach Zeichner gruppiert';

  @override
  String get libraryViewFiles => 'Dateien';

  @override
  String get readerSectionReading => 'Lesen';

  @override
  String get readerSectionAppearance => 'Darstellung';

  @override
  String get readerSectionPageTurning => 'Umblättern';

  @override
  String get viewSectionGeneral => 'Allgemein';

  @override
  String get viewSectionCards => 'Karten';

  @override
  String get viewSectionCatalog => 'Dieser Katalog';

  @override
  String get librarySectionView => 'Ansicht';

  @override
  String get librarySectionSort => 'Sortierung';

  @override
  String get settingsSectionAppearance => 'Darstellung';

  @override
  String get settingsSectionLibrary => 'Bibliothek';

  @override
  String get settingsStartupAnimation => 'Startanimation';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get settingsLanguageAutomatic => 'Automatisch';

  @override
  String get settingsSectionOther => 'Sonstiges';

  @override
  String get settingsStorage => 'Speicher';

  @override
  String storageUsedByApp(String size) {
    return 'Von der App belegt: $size';
  }

  @override
  String storageCovers(String size) {
    return 'Vorschaubilder $size';
  }

  @override
  String storageDatabase(String size) {
    return 'Datenbank $size';
  }

  @override
  String storageOther(String size) {
    return 'Protokoll und Symbole $size';
  }

  @override
  String storageLibrary(String size) {
    return 'Comics $size';
  }

  @override
  String storageRecentlyDeleted(String size) {
    return 'Zuletzt gelöscht (in Dateien) $size';
  }

  @override
  String storageFreeOf(String free, String total) {
    return '$free von $total frei';
  }

  @override
  String themeServerDark(String server) {
    return '$server dunkel';
  }

  @override
  String themeServerLight(String server) {
    return '$server hell';
  }

  @override
  String libraryFolderUsage(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Dateien',
      one: '1 Datei',
    );
    return '$_temp0 · $size';
  }

  @override
  String get readerClip => 'Ausschnitt teilen';

  @override
  String get readerClipHint => 'Ziehen, um einen Rahmen zu zeichnen';

  @override
  String get readerClipConfirm => 'Teilen';

  @override
  String readerClipSize(int width, int height) {
    return '$width × $height Pixel';
  }

  @override
  String get readerClipShare => 'Teilen';

  @override
  String get readerClipCopy => 'Kopieren';

  @override
  String get readerClipSave => 'Speichern unter…';

  @override
  String get readerClipCopied => 'In die Zwischenablage kopiert';

  @override
  String get readerClipCopyFailed => 'Das Bild konnte nicht kopiert werden';

  @override
  String readerClipSaved(String path) {
    return 'Gespeichert unter $path';
  }

  @override
  String get settingsStartScreen => 'Startbildschirm';

  @override
  String get settingsStartLastVisited => 'Zuletzt besucht';

  @override
  String get settingsStartCatalogList => 'Katalogliste';

  @override
  String get settingsSectionStartup => 'Start';

  @override
  String get catalogsImportOffer => 'Kataloge aus ComicCatcher 0.7 importieren';

  @override
  String get catalogsImportTitle => 'Aus ComicCatcher 0.7 importieren';

  @override
  String catalogsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kataloge',
      one: '1 Katalog',
    );
    return '$_temp0, mit Anmeldungen und Suchen.';
  }

  @override
  String get catalogsImportLibrary => 'Seinen Bibliotheksordner verwenden?';

  @override
  String get catalogsImportAction => 'Importieren';

  @override
  String get uploadPageTitle => 'Comics hinzufügen';

  @override
  String get uploadPageChoose => 'Comic-Dateien (CBZ, CBR, CB7, CBT oder PDF)';

  @override
  String get uploadPageSend => 'Senden';

  @override
  String get uploadPageWaiting => 'Wartet…';

  @override
  String uploadPageAdded(String name) {
    return 'Als $name zur Bibliothek hinzugefügt';
  }

  @override
  String uploadPageNotComic(String name) {
    return '$name ist keine Comic-Datei (CBZ, CBR, CB7, CBT oder PDF).';
  }

  @override
  String get uploadPageFailed => 'Konnte nicht gesendet werden.';

  @override
  String uploadPageNote(String app) {
    return 'Die Dateien kommen direkt in die Bibliothek von $app, solange der Bildschirm dafür geöffnet ist.';
  }

  @override
  String get tvUploadTitle => 'Comics von einem anderen Gerät hinzufügen';

  @override
  String get tvUploadAbout =>
      'Von dieser Seite gesendete Comic-Dateien werden zur Bibliothek hinzugefügt, solange dieser Bildschirm geöffnet ist.';

  @override
  String get tvUploadAdded => 'Hinzugefügt';

  @override
  String get tvPageHttps => 'Verschlüsselte Verbindung verwenden';

  @override
  String get tvPageUnencrypted =>
      'Keine Verschlüsselung. Über diese Seite gesendete Daten gehen unverschlüsselt durch Ihr Heimnetz.';

  @override
  String get tvPageEncrypted =>
      'Verschlüsselung aktiviert. Wenn ein Browser diese Seite zum ersten Mal öffnet, warnt er vor diesem Gerät. Wählen Sie Fortfahren (oft unter Erweitert).';

  @override
  String popoverAppliesToSelected(int count) {
    return 'Gilt für die $count ausgewählten';
  }

  @override
  String get catalogKindOpds2 => 'OPDS-2.0-Katalog';

  @override
  String get catalogKindOpds12 => 'OPDS-1.2-Katalog';

  @override
  String get catalogNeedsOpds2 => 'Erfordert einen OPDS-2.0-Katalog';

  @override
  String get viewLayout => 'Layout';

  @override
  String get viewLayoutCards => 'Karten';

  @override
  String get viewLayoutMixed => 'Gemischt';

  @override
  String get viewLayoutLists => 'Listen';

  @override
  String get viewLayoutMixedDetail =>
      'Listen für die Navigation, Karten für Bücher';
}
