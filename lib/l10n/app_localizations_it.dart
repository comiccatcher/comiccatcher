// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get navLibrary => 'Libreria';

  @override
  String get navCatalogs => 'Cataloghi';

  @override
  String get navSettings => 'Impostazioni';

  @override
  String get commonDelete => 'Elimina';

  @override
  String get commonYes => 'Sì';

  @override
  String get commonNo => 'No';

  @override
  String get commonDetails => 'Dettagli';

  @override
  String get commonSelect => 'Seleziona';

  @override
  String get commonMarkRead => 'Segna come letto';

  @override
  String get commonMarkUnread => 'Segna come non letto';

  @override
  String get commonExpandAll => 'Espandi tutto';

  @override
  String get commonCollapseAll => 'Comprimi tutto';

  @override
  String get groupAlwaysCollapse => 'Comprimi sempre in questo catalogo';

  @override
  String get libraryTitle => 'Libreria';

  @override
  String get libraryHelpTitle => 'Comandi della libreria';

  @override
  String get libraryHelpLayout =>
      'Cambia vista (Cartelle, Raggruppata, Griglia)';

  @override
  String get libraryHelpBulk => 'Azione multipla (Elimina)';

  @override
  String get libraryHelpGrouping =>
      'Cambia raggruppamento (Serie, Editore, Sceneggiatore, Artista)';

  @override
  String get libraryHelpMarkRead => 'Segna la selezione come letta';

  @override
  String get libraryHelpMarkUnread => 'Segna la selezione come non letta';

  @override
  String get libraryHelpEscape => 'Esci dalla selezione o sali di una cartella';

  @override
  String get libraryScan => 'Scansiona libreria';

  @override
  String get libraryViewPreferences => 'Opzioni di visualizzazione';

  @override
  String get libraryDeleteSelected => 'Elimina selezionati';

  @override
  String get libraryEmpty => 'La tua libreria è vuota';

  @override
  String get libraryEmptyHint =>
      'Tocca l\'icona di scansione in alto per cercare nella cartella della libreria.';

  @override
  String libraryEmptyTvHint(String icon) {
    return 'Scarica fumetti dai cataloghi configurati, oppure invia file da un telefono o da un computer con il pulsante $icon qui sopra.';
  }

  @override
  String libraryFolder(String path) {
    return 'Cartella: $path';
  }

  @override
  String get libraryFolderEmpty => 'Questa cartella è vuota';

  @override
  String get libraryMarkGroupRead => 'Segna gruppo come letto';

  @override
  String get libraryMarkGroupUnread => 'Segna gruppo come non letto';

  @override
  String get libraryDeleteGroup => 'Elimina gruppo';

  @override
  String get libraryConfirmDeletion => 'Conferma eliminazione';

  @override
  String libraryDeleteGroupMessage(String group) {
    return 'Eliminare tutti i fumetti in «$group»? I file verranno rimossi definitivamente.';
  }

  @override
  String libraryLoadError(String error) {
    return 'Errore nel caricamento della libreria: $error';
  }

  @override
  String get libraryScanning => 'Scansione della libreria...';

  @override
  String libraryScanProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get libraryDeleteComic => 'Elimina fumetto';

  @override
  String libraryDeleteComicMessage(String title) {
    return 'Vuoi davvero eliminare $title dal disco e dalla libreria?';
  }

  @override
  String get libraryThisComic => 'questo fumetto';

  @override
  String get libraryShowLabels => 'Mostra etichette';

  @override
  String get libraryMiscGrouping => 'Raggruppa sparsi';

  @override
  String get libraryFileMode => 'File';

  @override
  String get libraryGridMode => 'Tutti i fumetti';

  @override
  String get libraryGroupMode => 'Raggruppati';

  @override
  String get libraryViewMode => 'Modalità di visualizzazione';

  @override
  String get libraryCardSize => 'Dimensione schede';

  @override
  String get librarySmallerCards => 'Schede più piccole (Maiusc+Z)';

  @override
  String get libraryLargerCards => 'Schede più grandi (Z)';

  @override
  String get librarySeries => 'Serie';

  @override
  String get libraryPublisher => 'Editore';

  @override
  String get libraryWriter => 'Sceneggiatore';

  @override
  String get libraryArtist => 'Artista';

  @override
  String get libraryGroupBy => 'Raggruppa per';

  @override
  String get libraryTitleLabel => 'Titolo';

  @override
  String get libraryLabelFocus => 'Etichetta principale';

  @override
  String get catalogLabelAsSent => 'Titolo del server';

  @override
  String get librarySortAlpha => 'A-Z';

  @override
  String get libraryDateAdded => 'Data di aggiunta';

  @override
  String get libraryPublicationDate => 'Data di pubblicazione';

  @override
  String get libraryLastRead => 'Ultima lettura';

  @override
  String get librarySortBy => 'Ordina per';

  @override
  String get libraryAscending => 'Crescente';

  @override
  String get libraryDescending => 'Decrescente';

  @override
  String get librarySortDirection => 'Direzione di ordinamento';

  @override
  String get libraryBulkDelete => 'Conferma eliminazione multipla';

  @override
  String libraryBulkDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vuoi davvero eliminare definitivamente $count fumetti?',
      one: 'Vuoi davvero eliminare definitivamente 1 fumetto?',
    );
    return '$_temp0\nL\'operazione non si può annullare ed eliminerà i file dal disco.';
  }

  @override
  String get commonCancel => 'Annulla';

  @override
  String get commonEdit => 'Modifica';

  @override
  String get keyArrows => 'Frecce';

  @override
  String get catalogsTitle => 'Cataloghi';

  @override
  String get catalogsHelpTitle => 'Comandi di selezione catalogo';

  @override
  String get catalogsHelpSection => 'ELENCO FEED';

  @override
  String get catalogsHelpNavigate => 'Spostati tra i cataloghi';

  @override
  String get catalogsHelpOpen => 'Apri il catalogo selezionato';

  @override
  String get catalogsHelpAdd => 'Aggiungi un nuovo catalogo OPDS';

  @override
  String get catalogsAdd => 'Aggiungi catalogo';

  @override
  String get catalogsEmpty => 'Nessun catalogo aggiunto.';

  @override
  String get catalogsEmptyHint =>
      'Tocca il pulsante + per aggiungere un nuovo catalogo OPDS.';

  @override
  String catalogsEmptyTvHint(String icon) {
    return 'Aggiungi un catalogo da un telefono o da un computer con il pulsante $icon qui sopra.';
  }

  @override
  String catalogsLoadError(String error) {
    return 'Errore nel caricamento dei cataloghi: $error';
  }

  @override
  String get catalogMenuTooltip => 'Opzioni catalogo';

  @override
  String get catalogAddTitle => 'Aggiungi nuovo catalogo';

  @override
  String get catalogEditTitle => 'Modifica catalogo';

  @override
  String get catalogConnection => 'Connessione';

  @override
  String get catalogName => 'Nome';

  @override
  String get catalogNameRequired => 'Inserisci un nome';

  @override
  String get catalogUrl => 'URL';

  @override
  String get catalogUrlRequired => 'Inserisci un URL';

  @override
  String get catalogUrlInvalid => 'Inserisci un URL valido';

  @override
  String get catalogAuthentication => 'Autenticazione';

  @override
  String get catalogAuthNone => 'Nessuna';

  @override
  String get catalogAuthBasic => 'Nome utente / Password';

  @override
  String get catalogAuthBearer => 'Token Bearer';

  @override
  String get catalogAuthApiKey => 'Chiave API';

  @override
  String get catalogUsername => 'Nome utente';

  @override
  String get catalogPassword => 'Password';

  @override
  String get catalogToken => 'Token';

  @override
  String get catalogVerifySsl => 'Verifica certificati SSL';

  @override
  String get catalogVerifySslHint =>
      'Disattiva se il server usa un certificato autofirmato o non valido.';

  @override
  String get catalogCustomHeaders => 'Intestazioni personalizzate';

  @override
  String get catalogCustomHeadersHint =>
      'Nome-Intestazione: Valore (uno per riga)\nes. User-Agent: Foliate/3.3.0';

  @override
  String get catalogTesting => 'Verifica in corso...';

  @override
  String get catalogTestConnection => 'Verifica connessione';

  @override
  String get catalogBrowsing => 'Navigazione';

  @override
  String get catalogPagingStyle => 'Stile di paginazione';

  @override
  String get catalogPagingScrolled => 'Continuo / Scorrimento';

  @override
  String get catalogPagingPaged => 'Navigazione a pagine';

  @override
  String get catalogSkipDetail => 'Salta la schermata dei dettagli';

  @override
  String get catalogSave => 'Salva catalogo';

  @override
  String get catalogDeleteTitle => 'Elimina catalogo';

  @override
  String catalogDeleteMessage(String name) {
    return 'Vuoi davvero eliminare il catalogo «$name»?';
  }

  @override
  String get commonRetry => 'Riprova';

  @override
  String get commonRefresh => 'Aggiorna';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get browserHelpTitle => 'Comandi del browser';

  @override
  String get browserHelpLayout => 'Cambia vista / paginazione';

  @override
  String get browserHelpBulk => 'Azione multipla (Scarica)';

  @override
  String browserPosition(int item, int total, int page) {
    return 'Elemento $item di $total · Pagina $page';
  }

  @override
  String get browserFilterSort => 'Filtra e ordina';

  @override
  String get browserViewOptions => 'Opzioni di visualizzazione';

  @override
  String get browserLoadError => 'Impossibile caricare la pagina del catalogo';

  @override
  String get browserNoDownloads => 'Nessun download disponibile';

  @override
  String get browserNoDownloadsMessage =>
      'Nessuno degli elementi selezionati ha link per il download.';

  @override
  String get browserBulkDownload => 'Conferma download multiplo';

  @override
  String browserBulkDownloadMessage(String items) {
    return 'Vuoi davvero scaricare $items?';
  }

  @override
  String pagingLoadingOf(int page, int total) {
    return 'Pagina $page (di $total)';
  }

  @override
  String pagingLoading(int page) {
    return 'Caricamento pagina $page…';
  }

  @override
  String pagingPageOf(int page, int total) {
    return 'Pagina $page di $total';
  }

  @override
  String pagingPage(int page) {
    return 'Pagina $page';
  }

  @override
  String get pagingFirst => 'Prima pagina';

  @override
  String get pagingPrevious => 'Pagina precedente';

  @override
  String get pagingNext => 'Pagina successiva';

  @override
  String get pagingLast => 'Ultima pagina';

  @override
  String get feedBrowseTab => 'Sfoglia';

  @override
  String get feedSearchTab => 'Cerca';

  @override
  String get feedCloseTabs => 'Chiudi ricerca';

  @override
  String get feedControlsHelpSection => 'COMANDI DEL FEED';

  @override
  String get feedControlsHelpBrowse => 'Passa alla scheda Sfoglia';

  @override
  String get feedControlsHelpSearch => 'Passa alla scheda Cerca';

  @override
  String get viewCardSize => 'Dimensione schede';

  @override
  String get viewDisplay => 'Visualizzazione';

  @override
  String get viewScrolled => 'A scorrimento';

  @override
  String get viewPaged => 'A pagine';

  @override
  String get viewShowLabels => 'Mostra etichette';

  @override
  String get viewShowPathBar => 'Mostra barra del percorso';

  @override
  String get crumbHome => 'Home';

  @override
  String get crumbBackHome => 'Torna alla home del catalogo';

  @override
  String get crumbJumpStart => 'Torna all\'inizio';

  @override
  String get selectMode => 'Modalità selezione';

  @override
  String get searchPageTitle => 'Cerca nel catalogo';

  @override
  String get searchHint => 'Inserisci la ricerca...';

  @override
  String get searchButton => 'Cerca';

  @override
  String get searchHistory => '🕒 Cronologia';

  @override
  String get searchFavorites => '⭐ Preferiti';

  @override
  String get searchClearHistory => 'Cancella cronologia';

  @override
  String get searchUnsupported => 'Questo catalogo non supporta la ricerca.';

  @override
  String get searchPin => 'Aggiungi ai preferiti';

  @override
  String get commonRemove => 'Rimuovi';

  @override
  String get searchHelpTitle => 'Pannello di ricerca';

  @override
  String get searchHelpSection => 'PANNELLO DI RICERCA';

  @override
  String get searchHelpFocus => 'Vai alla casella di ricerca';

  @override
  String get searchHelpSearch => 'Cerca con l\'elemento selezionato';

  @override
  String get searchHelpDown => 'Dalla casella di ricerca all\'elenco';

  @override
  String get searchHelpUp => 'Dall\'elenco alla casella di ricerca';

  @override
  String get searchHelpSwitch => 'Passa tra Cronologia e Preferiti';

  @override
  String get searchHelpDelete => 'Elimina l\'elemento selezionato';

  @override
  String get searchHelpPin => 'Aggiungi ai preferiti (solo Cronologia)';

  @override
  String get keyDown => 'Giù';

  @override
  String get keyUp => 'Su';

  @override
  String get keyLeftRight => 'Sinistra / Destra';

  @override
  String get detailUnknownBook => 'Libro sconosciuto';

  @override
  String get detailReadLibraryCopy => 'Leggi la copia in libreria';

  @override
  String detailNote(String notes) {
    return 'Nota: $notes';
  }

  @override
  String get detailStreamingUnavailable =>
      'Streaming delle pagine non disponibile';

  @override
  String get detailHelpTitleLibrary => 'Comandi dei dettagli (libreria)';

  @override
  String get detailHelpTitleCatalog => 'Comandi dei dettagli del fumetto';

  @override
  String get detailHelpSection => 'COMANDI DEI DETTAGLI';

  @override
  String get detailHelpRead => 'Leggi questo fumetto';

  @override
  String get detailHelpDownload => 'Scarica questo fumetto';

  @override
  String get detailHelpScroll => 'Scorri i dettagli';

  @override
  String get detailHelpPage => 'Scorri di una pagina, all\'inizio o alla fine';

  @override
  String get detailHelpBack => 'Indietro';

  @override
  String get keyPaging => 'Pag Su / Pag Giù / Home / Fine';

  @override
  String detailFinished(int total) {
    return 'Completato: $total pagine lette';
  }

  @override
  String detailPageOfPercent(int current, int total, int percent) {
    return 'Pagina $current di $total ($percent%)';
  }

  @override
  String detailPageOf(int current, int total) {
    return 'Pagina $current di $total';
  }

  @override
  String detailPages(int total) {
    return '$total pagine';
  }

  @override
  String detailProgress(int percent) {
    return 'Avanzamento: $percent%';
  }

  @override
  String get detailShowLess => 'Mostra meno';

  @override
  String get detailShowMore => 'Mostra di più';

  @override
  String get detailReadNow => 'Leggi ora';

  @override
  String get detailReadAgain => 'Rileggi';

  @override
  String get detailResume => 'Riprendi';

  @override
  String get detailDownload => 'Scarica';

  @override
  String get detailBookDetails => 'Dettagli del libro';

  @override
  String get detailRelated => 'Correlati';

  @override
  String get detailPending => 'In attesa...';

  @override
  String get detailDownloading => 'Download in corso...';

  @override
  String get detailDownloaded => 'Scaricato';

  @override
  String detailFailed(String error) {
    return 'Non riuscito: $error';
  }

  @override
  String get detailUnknownError => 'Errore sconosciuto';

  @override
  String get detailRetryDownload => 'Riprova il download';

  @override
  String get detailFilePath => 'Percorso del file';

  @override
  String get detailGenre => 'Genere';

  @override
  String get detailSubjects => 'Argomenti';

  @override
  String get detailLinks => 'Link';

  @override
  String labelColon(String label) {
    return '$label:';
  }

  @override
  String get roleWriter => 'Sceneggiatore';

  @override
  String get roleAuthor => 'Autore';

  @override
  String get roleArtist => 'Artista';

  @override
  String get rolePenciller => 'Disegnatore';

  @override
  String get roleInker => 'Inchiostratore';

  @override
  String get roleColorist => 'Colorista';

  @override
  String get roleLetterer => 'Letterista';

  @override
  String get roleCoverArtist => 'Copertinista';

  @override
  String get roleEditor => 'Curatore';

  @override
  String get roleContributor => 'Collaboratore';

  @override
  String get seeAll => 'Altro';

  @override
  String seeAllCount(int total) {
    return 'Altro ($total)';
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
      other: '$count pagine',
      one: '1 pagina',
    );
    return '$_temp0';
  }

  @override
  String openInBrowser(String url) {
    return 'Apri nel browser: $url';
  }

  @override
  String get commonRead => 'Leggi';

  @override
  String get readerResetZoom => 'Azzera lo zoom al cambio pagina';

  @override
  String get readerPageNumber => 'Mostra il numero di pagina al cambio';

  @override
  String get readerTapTurn => 'Cambio pagina al tocco';

  @override
  String get readerSwipeTurn => 'Cambio pagina con scorrimento';

  @override
  String get readerTapZone => 'Larghezza zona di tocco';

  @override
  String get readerLastPage => 'Ultima pagina';

  @override
  String get readerFirstPage => 'Prima pagina';

  @override
  String get readerChooseBackground => 'Scegli il colore di sfondo';

  @override
  String get readerOffsetSwapped => 'Sfasamento doppia pagina invertito';

  @override
  String get readerOffsetReset => 'Sfasamento doppia pagina ripristinato';

  @override
  String get commonBack => 'Indietro';

  @override
  String get readerOpening => 'Apertura…';

  @override
  String get readerSettings => 'Impostazioni lettore';

  @override
  String get readerEnterFullScreen => 'Schermo intero';

  @override
  String get readerExitFullScreen => 'Esci da schermo intero';

  @override
  String get readerExit => 'Esci dal lettore';

  @override
  String get readerShowHelp => 'Mostra aiuto';

  @override
  String get readerPageQuality => 'Qualità pagina';

  @override
  String get readerQualityFast => 'Veloce';

  @override
  String get readerQualitySmooth => 'Morbida';

  @override
  String get readerPageScaling => 'Adattamento pagina';

  @override
  String get readerFitPage => 'Adatta alla finestra';

  @override
  String get readerFitWidth => 'Larghezza intera';

  @override
  String get readerFitHeight => 'Altezza intera';

  @override
  String get readerFitOriginal => 'Dimensione originale';

  @override
  String get readerFitCustom => 'Zoom personalizzato';

  @override
  String get readerDisplayMode => 'Impaginazione';

  @override
  String get readerLayoutSingle => 'Pagina singola';

  @override
  String get readerLayoutSpread => 'Doppia pagina';

  @override
  String get readerLayoutAuto => 'Impaginazione automatica';

  @override
  String get readerFirstPageCover => 'La prima pagina è la copertina';

  @override
  String get readerSwapOffset => 'Inverti sfasamento doppia pagina';

  @override
  String get readerReadingFlow => 'Senso di lettura';

  @override
  String get readerLtr => 'Da sinistra a destra';

  @override
  String get readerRtl => 'Da destra a sinistra';

  @override
  String get readerContinuous => 'Verticale continuo';

  @override
  String get readerTurnSlide => 'Scorrimento';

  @override
  String get readerTurnImmediate => 'Immediato';

  @override
  String get readerTurnDisabled => 'Disattivato';

  @override
  String get readerBackground => 'Colore di sfondo';

  @override
  String get readerBgBlack => 'Nero';

  @override
  String get readerBgWhite => 'Bianco';

  @override
  String get readerBgCustom => 'Colore personalizzato...';

  @override
  String get readerBgMedian => 'Campionamento: mediana dei bordi';

  @override
  String get readerBgVibrant => 'Campionamento: bordi vivaci';

  @override
  String get readerBgContrast => 'Campionamento: cornice a contrasto';

  @override
  String get readerBgSmooth => 'Campionamento: media temporale dei bordi';

  @override
  String get readerBgGradient => 'Campionamento: gradiente a 4 bordi';

  @override
  String get readerBgClean => 'Campionamento: margine pulito';

  @override
  String get readerBgVibe => 'Campionamento: atmosfera uniforme';

  @override
  String get readerBgVibeGradient => 'Campionamento: atmosfera sfumata';

  @override
  String get readerBgTemporalVibe => 'Campionamento: atmosfera temporale';

  @override
  String get readerDeYellow => 'Contrasto automatico (togli il giallo)';

  @override
  String get readerExitTooltip => 'Esci dal lettore';

  @override
  String readerPagePlaceholder(int page) {
    return 'Pagina\n$page';
  }

  @override
  String get readerHelpTitle => 'Comandi del lettore';

  @override
  String get readerHelpNavigation => 'NAVIGAZIONE';

  @override
  String get readerHelpPanTurn => 'Sposta o cambia pagina (SaD/DaS)';

  @override
  String get readerHelpPanNextPrev => 'Sposta o pagina succ. / prec.';

  @override
  String get readerHelpStepPan => 'Sposta a passi o pagina succ. / prec.';

  @override
  String get readerHelpOverlays => 'Mostra / nascondi i controlli';

  @override
  String get readerHelpInfo => 'Mostra informazioni sul libro';

  @override
  String get readerHelpMenu => 'Mostra le impostazioni del lettore';

  @override
  String get readerHelpFirstLast => 'Prima / ultima pagina';

  @override
  String get readerHelpPrevNextBook =>
      'Libro precedente / successivo (secondo il senso)';

  @override
  String get readerHelpSwipe => 'Cambio pagina (2 dita o trascinamento)';

  @override
  String get readerHelpFullscreen => 'Schermo intero sì / no';

  @override
  String get readerHelpZoomPan => 'ZOOM E SPOSTAMENTO';

  @override
  String get readerHelpDynamicZoom => 'Zoom dinamico';

  @override
  String get readerHelpPinch => 'Zoom dinamico con trackpad';

  @override
  String get readerHelpStepZoom => 'Zoom a passi';

  @override
  String get readerHelpResetZoom => 'Azzera zoom (adatta pagina)';

  @override
  String get readerHelpCycleZoom => 'Alterna i livelli di zoom';

  @override
  String get readerHelpDragPan => 'Sposta con zoom attivo (mouse/2 dita)';

  @override
  String get readerHelpFlowLayout => 'SENSO E IMPAGINAZIONE';

  @override
  String get readerHelpCycleFlow =>
      'Alterna il senso di lettura (SaD > DaS > Cont)';

  @override
  String get readerHelpCycleDisplay =>
      'Alterna l\'impaginazione (Singola > Doppia > Auto)';

  @override
  String get readerHelpSwapOffset => 'Inverti sfasamento doppia pagina';

  @override
  String get readerHelpCycleFit =>
      'Alterna l\'adattamento (Adatta > Larghezza > Altezza > 1:1)';

  @override
  String get readerHelpSmartScroll => 'SCORRIMENTO INTELLIGENTE';

  @override
  String get readerHelpFlowPan =>
      'Sposta nel senso di lettura, poi cambia pagina';

  @override
  String get readerHelpOppositePan =>
      'Sposta contro il senso, poi cambia pagina';

  @override
  String get readerHelpBumper => 'Al bordo serve una seconda pressione';

  @override
  String get keyLeftRightArrows => 'Sinistra / Destra';

  @override
  String get keyUpDown => 'Su / Giù';

  @override
  String get keyEnterReturn => 'Invio';

  @override
  String get keySwipeDrag => 'Scorri / Trascina';

  @override
  String get keyCtrlWheel => 'Ctrl + rotella';

  @override
  String get keyPinch => 'Pizzico';

  @override
  String get keyDoubleClick => 'Doppio clic';

  @override
  String get keyDrag => 'Trascina';

  @override
  String get keySpaceWheelDown => 'Spazio / rotella giù';

  @override
  String get keyShiftSpaceUp => 'Maiusc+Spazio / Su';

  @override
  String get keyPageEdge => 'Bordo pagina';

  @override
  String get readerNextComic => 'Fumetto successivo';

  @override
  String get readerPreviousComic => 'Fumetto precedente';

  @override
  String get readerNoCover => 'Nessuna copertina';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get settingsThemeMode => 'Tema';

  @override
  String get settingsUiScale => 'Scala interfaccia';

  @override
  String get settingsSmaller => 'Più piccolo (Ctrl + -)';

  @override
  String get settingsLarger => 'Più grande (Ctrl + +)';

  @override
  String get settingsInterfaceMode => 'Interfaccia';

  @override
  String get keepModeTitle => 'Mantenere questa interfaccia?';

  @override
  String keepModeMessage(int seconds) {
    return 'Ritorno a TV tra $seconds s.';
  }

  @override
  String get keepModeSwitchBack => 'Torna indietro';

  @override
  String get keepModeKeep => 'Mantieni';

  @override
  String settingsModeAutomatic(String mode) {
    return 'Automatica ($mode)';
  }

  @override
  String get modeDesktop => 'Desktop';

  @override
  String get modeTouch => 'Touch';

  @override
  String get modeTv => 'TV';

  @override
  String get settingsUiSounds => 'Suoni dell\'interfaccia';

  @override
  String get soundOff => 'Disattivati';

  @override
  String get soundImperceptible => 'Impercettibili';

  @override
  String get soundQuiet => 'Bassi';

  @override
  String get soundNormal => 'Normali';

  @override
  String get settingsLibraryFolder => 'Cartella della libreria';

  @override
  String get settingsAllowNonComics =>
      'Consenti download di formati non fumetto (es. EPUB/MOBI)';

  @override
  String get settingsDebug => 'Debug';

  @override
  String get settingsAdvanced => 'Avanzate';

  @override
  String get settingsAlwaysCollapseMenu =>
      'Mostra «Comprimi sempre» nei menu dei gruppi dei cataloghi';

  @override
  String get settingsDebugZoom => 'Mostra livello di zoom nel lettore';

  @override
  String get settingsDebugBar => 'Mostra barra di debug nei cataloghi';

  @override
  String get settingsDebugLog => 'Vedi log recente';

  @override
  String get settingsInputDiagnostics => 'Diagnostica input…';

  @override
  String get settingsMaintenance => 'Manutenzione';

  @override
  String get settingsMaintenanceHint =>
      'Operazioni di manutenzione per liberare spazio o correggere il database:';

  @override
  String get settingsClearImageCache => 'Svuota cache immagini';

  @override
  String get settingsImageCacheCleared => 'Cache immagini svuotata!';

  @override
  String get settingsClearDataCache => 'Svuota cache dati';

  @override
  String get settingsDataCacheCleared => 'Cache dati svuotata!';

  @override
  String get settingsWipeLibrary => 'Azzera database libreria';

  @override
  String get settingsWipeLibraryMessage =>
      'Vuoi davvero azzerare il database locale della libreria?\n\nATTENZIONE: verranno cancellati definitivamente tutti i progressi di lettura dei fumetti locali. Il database verrà ricostruito automaticamente alla prossima visita alla Libreria.';

  @override
  String get settingsWipe => 'Azzera';

  @override
  String get settingsLibraryWiped =>
      'Il database locale della libreria è stato svuotato.';

  @override
  String get settingsAbout => 'Informazioni';

  @override
  String get settingsAppDescription =>
      'Browser, streamer, downloader e lettore di fumetti per cataloghi OPDS';

  @override
  String get settingsProjectHome => 'Pagina del progetto su GitHub';

  @override
  String get settingsLicenses => 'Licenze open source';

  @override
  String get themeLight => 'Classico chiaro';

  @override
  String get themeDark => 'Classico scuro';

  @override
  String get themeOled => 'Nero';

  @override
  String get themeBlue => 'Blu scuro';

  @override
  String get themeLightBlue => 'Blu chiaro';

  @override
  String get folderChange => 'Cambia cartella...';

  @override
  String get folderWhere => 'Dov\'è?';

  @override
  String get folderFilesBefore => 'La libreria si trova nell\'app File, in';

  @override
  String get folderFilesLocation => 'Sul mio iPad (o iPhone) › ComicCatcher';

  @override
  String get folderFilesAfter =>
      'I fumetti scaricati vengono salvati lì, e puoi anche copiarci i tuoi con l\'app File.';

  @override
  String get commonOk => 'OK';

  @override
  String get commonSave => 'Salva';

  @override
  String folderUpdated(String name) {
    return 'Cartella della libreria impostata su: $name';
  }

  @override
  String get folderChoose => 'Scegli cartella...';

  @override
  String get folderChooseHint =>
      'La libreria è nella memoria privata dell\'app, che le altre app non possono raggiungere. Scegli una cartella da cui leggere i fumetti; anche i download andranno lì.';

  @override
  String get storageTitle => 'Fumetti nella memoria dell\'app';

  @override
  String storageComics(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fumetti',
      one: '1 fumetto',
    );
    return '$_temp0 ($size)';
  }

  @override
  String storageMessage(int count, String comics, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$comics si trovano nella memoria privata dell\'app, che le altre app non possono raggiungere e che viene cancellata quando l\'app viene disinstallata.\n\nSpostarli in $folder?',
      one:
          '$comics si trova nella memoria privata dell\'app, che le altre app non possono raggiungere e che viene cancellata quando l\'app viene disinstallata.\n\nSpostarlo in $folder?',
    );
    return '$_temp0';
  }

  @override
  String get storageMove => 'Sposta';

  @override
  String get storageLeave => 'Lascia';

  @override
  String storageMoving(int done, int total) {
    return 'Spostamento $done di $total...';
  }

  @override
  String get storageDeleting => 'Eliminazione...';

  @override
  String storageMoved(String comics, String folder) {
    return '$comics spostati in $folder';
  }

  @override
  String storageDeleted(String comics) {
    return '$comics eliminati';
  }

  @override
  String storageStopped(int done, int total, String error) {
    return 'Interrotto dopo $done di $total: $error';
  }

  @override
  String storageLeft(int count, String size) {
    return 'Fumetti rimasti nella memoria dell\'app: $count ($size)';
  }

  @override
  String get storageMoveOrDelete => 'Sposta o elimina...';

  @override
  String get colorSelect => 'Scegli colore';

  @override
  String get colorHex => 'Esadecimale';

  @override
  String get downloadsTitle => 'Download';

  @override
  String get downloadsClearCompleted => 'Rimuovi completati';

  @override
  String get downloadsNone => 'Nessun download attivo';

  @override
  String get downloadsCancel => 'Annulla download';

  @override
  String get downloadsRemove => 'Rimuovi dall\'elenco';

  @override
  String get tvSetupTitle => 'Configura da un altro dispositivo';

  @override
  String get tvSetupHowTo =>
      'Su un telefono o computer della stessa rete, inquadra il codice o apri:';

  @override
  String get tvSetupNoNetwork =>
      'Questo dispositivo non è connesso a una rete.';

  @override
  String get tvSetupStarting => 'Avvio…';

  @override
  String get tvSetupAccept => 'Accetta';

  @override
  String get tvSetupReject => 'Rifiuta';

  @override
  String tvSetupAdd(String name, String url) {
    return 'Aggiungere il catalogo «$name» ($url)?';
  }

  @override
  String tvSetupSave(String name) {
    return 'Salvare le modifiche a «$name»?';
  }

  @override
  String tvSetupSaveRenamed(String name, String newName) {
    return 'Salvare le modifiche a «$name» (rinominato «$newName»)?';
  }

  @override
  String tvSetupDelete(String name) {
    return 'Eliminare il catalogo «$name»?';
  }

  @override
  String get connectionSuccess => 'RIUSCITA';

  @override
  String get connectionFailed => 'CONNESSIONE NON RIUSCITA';

  @override
  String get headerMore => 'Altro';

  @override
  String get helpDefaultTitle => 'Comandi';

  @override
  String get helpGlobalNavigation => 'NAVIGAZIONE GENERALE';

  @override
  String get helpJumpCatalogs => 'Vai all\'elenco dei cataloghi';

  @override
  String get helpJumpLibrary => 'Vai alla libreria';

  @override
  String get helpAdjustScale => 'Regola la scala dell\'interfaccia';

  @override
  String get helpResetScale => 'Ripristina la scala dell\'interfaccia';

  @override
  String get helpFullscreen => 'Schermo intero sì / no';

  @override
  String get helpRefresh => 'Aggiorna la vista corrente';

  @override
  String get helpQuit => 'Esci dall\'applicazione';

  @override
  String get helpHelp => 'AIUTO';

  @override
  String get helpToggle => 'Mostra / nascondi questo aiuto';

  @override
  String get helpClose => 'Fai clic ovunque o premi un tasto per chiudere';

  @override
  String get helpKeyboardCursor => 'CURSORE DA TASTIERA';

  @override
  String get helpCursorMove =>
      'Attiva il cursore e spostati tra le schede visibili';

  @override
  String get helpCursorOpen => 'Apri la scheda selezionata';

  @override
  String get helpCursorMenu => 'Apri il menu della scheda selezionata';

  @override
  String get helpCursorSelect => 'Seleziona / deseleziona la scheda';

  @override
  String get helpCursorExit => 'Esci dal cursore';

  @override
  String get helpViewControls => 'COMANDI DELLA VISTA';

  @override
  String get helpToggleLabels => 'Mostra / nascondi etichette';

  @override
  String get helpCardSize => 'Schede più grandi / più piccole';

  @override
  String get helpSelectMode => 'Attiva / disattiva la selezione multipla';

  @override
  String get helpToggleSections => 'Espandi / comprimi tutte le sezioni';

  @override
  String get helpToggleSection => 'Espandi / comprimi la sezione attiva';

  @override
  String get helpFollowLink => 'Apri il link della sezione (es. Vedi tutto)';

  @override
  String get keyCtrlArrows => 'Ctrl + frecce';

  @override
  String get keyMenu => 'Menu / Maiusc+F10';

  @override
  String get keySpace => 'Spazio';

  @override
  String get keyEscMouseOther => 'Esc / mouse / altro tasto';

  @override
  String get cardLoading => 'Caricamento';

  @override
  String get connectionGotIt => 'Ho capito';

  @override
  String downloadStarted(String title) {
    return 'Download di «$title» avviato';
  }

  @override
  String get libraryMiscGroup => 'Varie';

  @override
  String libraryMiscGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count varie',
    );
    return '$_temp0';
  }

  @override
  String setupPageApp(String device) {
    return 'ComicCatcher su $device';
  }

  @override
  String get setupPageCatalogs => 'Cataloghi';

  @override
  String get setupPageNone => 'Ancora nessuno.';

  @override
  String get setupPageAdd => 'Aggiungi un catalogo';

  @override
  String setupPageAsksChange(String app) {
    return '$app chiede conferma prima di ogni modifica.';
  }

  @override
  String setupPageEditTitle(String name) {
    return 'Modifica $name';
  }

  @override
  String get setupPageName => 'Nome';

  @override
  String get setupPageAddress => 'Indirizzo (URL)';

  @override
  String get setupPageMethod => 'Metodo';

  @override
  String get setupPageAuthNone => 'Nessuno';

  @override
  String get setupPageAuthBasic => 'Nome utente e password';

  @override
  String get setupPageAuthToken => 'Token';

  @override
  String get setupPageAuthApiKey => 'Chiave API';

  @override
  String get setupPageUsername => 'Nome utente';

  @override
  String get setupPagePassword => 'Password';

  @override
  String get setupPageUnchanged => '(invariata)';

  @override
  String get setupPageVerify => 'Verifica il certificato del server';

  @override
  String get setupPageSkip => 'Salta la schermata dei dettagli';

  @override
  String get setupPagePaging => 'Paginazione';

  @override
  String get setupPageScrolled => 'A scorrimento';

  @override
  String get setupPagePaged => 'A pagine';

  @override
  String get setupPageHeaders =>
      'Intestazioni personalizzate (una \"Nome: valore\" per riga)';

  @override
  String get setupPageSend => 'Invia a ComicCatcher';

  @override
  String setupPageAsksSave(String app) {
    return '$app chiede conferma prima di salvare.';
  }

  @override
  String get setupPageBack => 'Torna all\'elenco';

  @override
  String get setupPageDone => 'Fatto';

  @override
  String get setupPageNotDone => 'Non fatto';

  @override
  String get setupPageNeedsNameUrl =>
      'Un catalogo richiede un nome e un indirizzo.';

  @override
  String setupPageDeclined(String app) {
    return 'Non salvato: la modifica è stata rifiutata in $app.';
  }

  @override
  String setupPageSaved(String name) {
    return 'Salvato: «$name».';
  }

  @override
  String setupPageDeleted(String name) {
    return 'Eliminato: «$name».';
  }

  @override
  String get feedFallbackPage => 'Feed';

  @override
  String get feedFallbackBrowse => 'Sfoglia';

  @override
  String get feedFallbackPublications => 'Pubblicazioni';

  @override
  String get feedFallbackGroup => 'Gruppo';

  @override
  String get feedFallbackUp => 'Su';

  @override
  String get feedFallbackUntitled => 'Senza titolo';

  @override
  String get feedFallbackUnknown => 'Sconosciuto';

  @override
  String get libraryNoSeries => 'Volume unico';

  @override
  String get libraryUnknownPublisher => 'Editore sconosciuto';

  @override
  String get libraryUnknownWriter => 'Sceneggiatore sconosciuto';

  @override
  String get libraryUnknownArtist => 'Artista sconosciuto';

  @override
  String get libraryUnknownComic => 'Fumetto sconosciuto';

  @override
  String get libraryScanStarting => 'Avvio della scansione...';

  @override
  String get libraryScanDiscovering => 'Ricerca dei file...';

  @override
  String libraryScanUpdated(int current, int total) {
    return 'Aggiornati $current/$total...';
  }

  @override
  String settingsBuild(String commit) {
    return 'Build $commit';
  }

  @override
  String get settingsDevelopmentBuild => 'Build di sviluppo';

  @override
  String connectionConnected(String url, int status) {
    return 'Connessione riuscita a $url.\nCodice di stato: $status';
  }

  @override
  String connectionStatus(int status) {
    return 'Il server ha risposto con lo stato $status';
  }

  @override
  String connectionError(String detail) {
    return 'Errore: $detail';
  }

  @override
  String get connectionCloudflare =>
      'Questo server è protetto da un controllo del browser di Cloudflare che le app OPDS non possono superare.';

  @override
  String get storageAppPrivate => 'Memoria dell\'app (privata)';

  @override
  String get storageAppInFiles => 'Memoria dell\'app (in File)';

  @override
  String get libraryViewGrid => 'Tutti i fumetti';

  @override
  String get libraryViewBySeries => 'Raggruppati per serie';

  @override
  String get libraryViewByPublisher => 'Raggruppati per editore';

  @override
  String get libraryViewByWriter => 'Raggruppati per sceneggiatore';

  @override
  String get libraryViewByArtist => 'Raggruppati per artista';

  @override
  String get libraryViewFiles => 'File';

  @override
  String get readerSectionReading => 'Lettura';

  @override
  String get readerSectionAppearance => 'Aspetto';

  @override
  String get readerSectionPageTurning => 'Cambio pagina';

  @override
  String get viewSectionGeneral => 'Generale';

  @override
  String get viewSectionCards => 'Schede';

  @override
  String get viewSectionCatalog => 'Questo catalogo';

  @override
  String get librarySectionView => 'Vista';

  @override
  String get librarySectionSort => 'Ordinamento';

  @override
  String get settingsSectionAppearance => 'Aspetto';

  @override
  String get settingsSectionLibrary => 'Libreria';

  @override
  String get settingsStartupAnimation => 'Animazione di avvio';

  @override
  String get settingsLanguage => 'Lingua';

  @override
  String get settingsLanguageAutomatic => 'Automatica';

  @override
  String get settingsSectionOther => 'Altro';

  @override
  String get settingsStorage => 'Spazio di archiviazione';

  @override
  String storageUsedByApp(String size) {
    return 'Usato dall\'app: $size';
  }

  @override
  String storageCovers(String size) {
    return 'Miniature $size';
  }

  @override
  String storageDatabase(String size) {
    return 'Database $size';
  }

  @override
  String storageOther(String size) {
    return 'Log e icone $size';
  }

  @override
  String storageLibrary(String size) {
    return 'Fumetti $size';
  }

  @override
  String storageRecentlyDeleted(String size) {
    return 'Eliminati di recente (in File) $size';
  }

  @override
  String storageFreeOf(String free, String total) {
    return '$free liberi su $total';
  }

  @override
  String themeServerDark(String server) {
    return '$server scuro';
  }

  @override
  String themeServerLight(String server) {
    return '$server chiaro';
  }

  @override
  String libraryFolderUsage(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString file',
      one: '1 file',
    );
    return '$_temp0 · $size';
  }

  @override
  String get readerClip => 'Ritaglia e condividi';

  @override
  String get readerClipHint => 'Trascina per disegnare un riquadro';

  @override
  String get readerClipConfirm => 'Ritaglia';

  @override
  String readerClipSize(int width, int height) {
    return '$width × $height pixel';
  }

  @override
  String get readerClipShare => 'Condividi';

  @override
  String get readerClipCopy => 'Copia';

  @override
  String get readerClipSave => 'Salva con nome…';

  @override
  String get readerClipCopied => 'Copiata negli appunti';

  @override
  String get readerClipCopyFailed => 'Impossibile copiare l\'immagine';

  @override
  String readerClipSaved(String path) {
    return 'Salvata in $path';
  }

  @override
  String get settingsStartScreen => 'Schermata iniziale';

  @override
  String get settingsStartLastVisited => 'Ultima visitata';

  @override
  String get settingsStartCatalogList => 'Elenco dei cataloghi';

  @override
  String get settingsSectionStartup => 'Avvio';

  @override
  String get catalogsImportOffer => 'Importa i cataloghi da ComicCatcher 0.7';

  @override
  String get catalogsImportTitle => 'Importa da ComicCatcher 0.7';

  @override
  String catalogsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cataloghi',
      one: '1 catalogo',
    );
    return '$_temp0, con accessi e ricerche.';
  }

  @override
  String get catalogsImportLibrary => 'Usare la sua cartella della libreria?';

  @override
  String get catalogsImportAction => 'Importa';

  @override
  String get uploadPageTitle => 'Aggiungi fumetti';

  @override
  String get uploadPageChoose => 'File di fumetti (CBZ, CBR, CB7, CBT o PDF)';

  @override
  String get uploadPageSend => 'Invia';

  @override
  String get uploadPageWaiting => 'In attesa…';

  @override
  String uploadPageAdded(String name) {
    return 'Aggiunto alla libreria come $name';
  }

  @override
  String uploadPageNotComic(String name) {
    return '$name non è un file di fumetti (CBZ, CBR, CB7, CBT o PDF).';
  }

  @override
  String get uploadPageFailed => 'Impossibile inviarlo.';

  @override
  String uploadPageNote(String app) {
    return 'I file vanno direttamente nella libreria di $app, finché la sua schermata per questo è aperta.';
  }

  @override
  String get tvUploadTitle => 'Aggiungi fumetti da un altro dispositivo';

  @override
  String get tvUploadAbout =>
      'I file di fumetti inviati da quella pagina vengono aggiunti alla libreria finché questa schermata è aperta.';

  @override
  String get tvUploadAdded => 'Aggiunti';

  @override
  String get tvPageHttps => 'Usa connessione crittografata';

  @override
  String get tvPageUnencrypted =>
      'Nessuna crittografia. I dati inviati da quella pagina attraversano la tua rete domestica senza crittografia.';

  @override
  String get tvPageEncrypted =>
      'Crittografia attiva. La prima volta che un browser apre quella pagina, mostrerà un avviso su questo dispositivo. Scegli di procedere (spesso in Avanzate).';

  @override
  String popoverAppliesToSelected(int count) {
    return 'Si applica ai $count selezionati';
  }

  @override
  String get catalogKindOpds2 => 'Catalogo OPDS 2.0';

  @override
  String get catalogKindOpds12 => 'Catalogo OPDS 1.2';

  @override
  String get catalogNeedsOpds2 => 'Richiede un catalogo OPDS 2.0';

  @override
  String get viewLayout => 'Layout';

  @override
  String get viewLayoutCards => 'Schede';

  @override
  String get viewLayoutMixed => 'Misto';

  @override
  String get viewLayoutLists => 'Elenchi';

  @override
  String get viewLayoutMixedDetail =>
      'Elenchi per la navigazione, schede per i libri';
}
