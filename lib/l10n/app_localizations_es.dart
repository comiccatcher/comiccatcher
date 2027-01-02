// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navCatalogs => 'Catálogos';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get commonYes => 'Sí';

  @override
  String get commonNo => 'No';

  @override
  String get commonDetails => 'Detalles';

  @override
  String get commonSelect => 'Seleccionar';

  @override
  String get commonMarkRead => 'Marcar como leído';

  @override
  String get commonMarkUnread => 'Marcar como no leído';

  @override
  String get commonExpandAll => 'Expandir todo';

  @override
  String get commonCollapseAll => 'Contraer todo';

  @override
  String get groupAlwaysCollapse => 'Contraer siempre en este catálogo';

  @override
  String get libraryTitle => 'Biblioteca';

  @override
  String get libraryHelpTitle => 'Controles de la biblioteca';

  @override
  String get libraryHelpLayout =>
      'Cambiar vista (carpetas, grupos, cuadrícula)';

  @override
  String get libraryHelpBulk => 'Acción en bloque (eliminar)';

  @override
  String get libraryHelpGrouping =>
      'Cambiar agrupación (serie, editorial, guionista, dibujante)';

  @override
  String get libraryHelpMarkRead => 'Marcar la selección como leída';

  @override
  String get libraryHelpMarkUnread => 'Marcar la selección como no leída';

  @override
  String get libraryHelpEscape => 'Salir de la selección o subir una carpeta';

  @override
  String get libraryScan => 'Analizar biblioteca';

  @override
  String get libraryViewPreferences => 'Opciones de vista';

  @override
  String get libraryDeleteSelected => 'Eliminar selección';

  @override
  String get libraryEmpty => 'Tu biblioteca está vacía';

  @override
  String get libraryEmptyHint =>
      'Toca el icono de análisis de arriba para buscar en la carpeta de tu biblioteca.';

  @override
  String libraryEmptyTvHint(String icon) {
    return 'Descarga cómics de tus catálogos configurados, o envía archivos desde un teléfono u ordenador con el botón $icon de arriba.';
  }

  @override
  String libraryFolder(String path) {
    return 'Carpeta: $path';
  }

  @override
  String get libraryFolderEmpty => 'Esta carpeta está vacía';

  @override
  String get libraryMarkGroupRead => 'Marcar grupo como leído';

  @override
  String get libraryMarkGroupUnread => 'Marcar grupo como no leído';

  @override
  String get libraryDeleteGroup => 'Eliminar grupo';

  @override
  String get libraryConfirmDeletion => 'Confirmar eliminación';

  @override
  String libraryDeleteGroupMessage(String group) {
    return '¿Eliminar todos los cómics de «$group»? Los archivos se borrarán para siempre.';
  }

  @override
  String libraryLoadError(String error) {
    return 'Error al cargar la biblioteca: $error';
  }

  @override
  String get libraryScanning => 'Analizando la biblioteca...';

  @override
  String libraryScanProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get libraryDeleteComic => 'Eliminar cómic';

  @override
  String libraryDeleteComicMessage(String title) {
    return '¿Seguro que quieres eliminar $title del disco y de la biblioteca?';
  }

  @override
  String get libraryThisComic => 'este cómic';

  @override
  String get libraryShowLabels => 'Mostrar etiquetas';

  @override
  String get libraryMiscGrouping => 'Agrupar sueltos';

  @override
  String get libraryFileMode => 'Carpetas';

  @override
  String get libraryGridMode => 'Todos los cómics';

  @override
  String get libraryGroupMode => 'Agrupado';

  @override
  String get libraryViewMode => 'Modo de vista';

  @override
  String get libraryCardSize => 'Tamaño de las tarjetas';

  @override
  String get librarySmallerCards => 'Tarjetas más pequeñas (Mayús+Z)';

  @override
  String get libraryLargerCards => 'Tarjetas más grandes (Z)';

  @override
  String get librarySeries => 'Serie';

  @override
  String get libraryPublisher => 'Editorial';

  @override
  String get libraryWriter => 'Guionista';

  @override
  String get libraryArtist => 'Dibujante';

  @override
  String get libraryGroupBy => 'Agrupar por';

  @override
  String get libraryTitleLabel => 'Título';

  @override
  String get libraryLabelFocus => 'Etiqueta principal';

  @override
  String get catalogLabelAsSent => 'Título del servidor';

  @override
  String get librarySortAlpha => 'A-Z';

  @override
  String get libraryDateAdded => 'Fecha de incorporación';

  @override
  String get libraryPublicationDate => 'Fecha de publicación';

  @override
  String get libraryLastRead => 'Última lectura';

  @override
  String get librarySortBy => 'Ordenar por';

  @override
  String get libraryAscending => 'Ascendente';

  @override
  String get libraryDescending => 'Descendente';

  @override
  String get librarySortDirection => 'Sentido del orden';

  @override
  String get libraryBulkDelete => 'Confirmar eliminación en bloque';

  @override
  String libraryBulkDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Seguro que quieres eliminar para siempre $count cómics?',
      one: '¿Seguro que quieres eliminar para siempre 1 cómic?',
    );
    return '$_temp0\nEsta acción no se puede deshacer y borrará los archivos del disco.';
  }

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonEdit => 'Editar';

  @override
  String get keyArrows => 'Flechas';

  @override
  String get catalogsTitle => 'Catálogos';

  @override
  String get catalogsHelpTitle => 'Controles de la lista de catálogos';

  @override
  String get catalogsHelpSection => 'LISTA DE CATÁLOGOS';

  @override
  String get catalogsHelpNavigate => 'Recorrer los catálogos';

  @override
  String get catalogsHelpOpen => 'Abrir el catálogo seleccionado';

  @override
  String get catalogsHelpAdd => 'Añadir un catálogo OPDS';

  @override
  String get catalogsAdd => 'Añadir catálogo';

  @override
  String get catalogsEmpty => 'Aún no hay catálogos.';

  @override
  String get catalogsEmptyHint =>
      'Toca el botón + para añadir un catálogo OPDS.';

  @override
  String catalogsEmptyTvHint(String icon) {
    return 'Añade un catálogo desde un teléfono u ordenador con el botón $icon de arriba.';
  }

  @override
  String catalogsLoadError(String error) {
    return 'Error al cargar los catálogos: $error';
  }

  @override
  String get catalogMenuTooltip => 'Opciones del catálogo';

  @override
  String get catalogAddTitle => 'Nuevo catálogo';

  @override
  String get catalogEditTitle => 'Editar catálogo';

  @override
  String get catalogConnection => 'Conexión';

  @override
  String get catalogName => 'Nombre';

  @override
  String get catalogNameRequired => 'Escribe un nombre';

  @override
  String get catalogUrl => 'URL';

  @override
  String get catalogUrlRequired => 'Escribe una URL';

  @override
  String get catalogUrlInvalid => 'Escribe una URL válida';

  @override
  String get catalogAuthentication => 'Autenticación';

  @override
  String get catalogAuthNone => 'Ninguna';

  @override
  String get catalogAuthBasic => 'Usuario / contraseña';

  @override
  String get catalogAuthBearer => 'Token (Bearer)';

  @override
  String get catalogAuthApiKey => 'Clave de API';

  @override
  String get catalogUsername => 'Usuario';

  @override
  String get catalogPassword => 'Contraseña';

  @override
  String get catalogToken => 'Token';

  @override
  String get catalogVerifySsl => 'Verificar certificados SSL';

  @override
  String get catalogVerifySslHint =>
      'Desmárcalo si el servidor usa un certificado autofirmado o no válido.';

  @override
  String get catalogCustomHeaders => 'Cabeceras personalizadas';

  @override
  String get catalogCustomHeadersHint =>
      'Header-Name: Value (una por línea)\np. ej. User-Agent: Foliate/3.3.0';

  @override
  String get catalogTesting => 'Probando...';

  @override
  String get catalogTestConnection => 'Probar conexión';

  @override
  String get catalogBrowsing => 'Navegación';

  @override
  String get catalogPagingStyle => 'Paginación';

  @override
  String get catalogPagingScrolled => 'Continua (desplazamiento)';

  @override
  String get catalogPagingPaged => 'Por páginas';

  @override
  String get catalogSkipDetail => 'Saltar la pantalla de detalles del libro';

  @override
  String get catalogSave => 'Guardar catálogo';

  @override
  String get catalogDeleteTitle => 'Eliminar catálogo';

  @override
  String catalogDeleteMessage(String name) {
    return '¿Seguro que quieres eliminar el catálogo «$name»?';
  }

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonRefresh => 'Actualizar';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get browserHelpTitle => 'Controles del explorador';

  @override
  String get browserHelpLayout => 'Cambiar vista / paginación';

  @override
  String get browserHelpBulk => 'Acción en bloque (descargar)';

  @override
  String browserPosition(int item, int total, int page) {
    return 'Elemento $item de $total · Página $page';
  }

  @override
  String get browserFilterSort => 'Filtrar y ordenar';

  @override
  String get browserViewOptions => 'Opciones de vista';

  @override
  String get browserLoadError => 'No se pudo cargar la página del catálogo';

  @override
  String get browserNoDownloads => 'No hay descargas disponibles';

  @override
  String get browserNoDownloadsMessage =>
      'Ninguno de los elementos seleccionados tiene enlace de descarga.';

  @override
  String get browserBulkDownload => 'Confirmar descarga en bloque';

  @override
  String browserBulkDownloadMessage(String items) {
    return '¿Seguro que quieres descargar $items?';
  }

  @override
  String pagingLoadingOf(int page, int total) {
    return 'Página $page (de $total)';
  }

  @override
  String pagingLoading(int page) {
    return 'Cargando la página $page…';
  }

  @override
  String pagingPageOf(int page, int total) {
    return 'Página $page de $total';
  }

  @override
  String pagingPage(int page) {
    return 'Página $page';
  }

  @override
  String get pagingFirst => 'Primera página';

  @override
  String get pagingPrevious => 'Página anterior';

  @override
  String get pagingNext => 'Página siguiente';

  @override
  String get pagingLast => 'Última página';

  @override
  String get feedBrowseTab => 'Explorar';

  @override
  String get feedSearchTab => 'Buscar';

  @override
  String get feedCloseTabs => 'Cerrar búsqueda';

  @override
  String get feedControlsHelpSection => 'CONTROLES DEL CATÁLOGO';

  @override
  String get feedControlsHelpBrowse => 'Ir a la pestaña Explorar';

  @override
  String get feedControlsHelpSearch => 'Ir a la pestaña Buscar';

  @override
  String get viewCardSize => 'Tamaño de las tarjetas';

  @override
  String get viewDisplay => 'Vista';

  @override
  String get viewScrolled => 'Desplazamiento';

  @override
  String get viewPaged => 'Páginas';

  @override
  String get viewShowLabels => 'Mostrar etiquetas';

  @override
  String get viewShowPathBar => 'Mostrar la ruta';

  @override
  String get crumbHome => 'Inicio';

  @override
  String get crumbBackHome => 'Volver al inicio del catálogo';

  @override
  String get crumbJumpStart => 'Volver al principio';

  @override
  String get selectMode => 'Modo selección';

  @override
  String get searchPageTitle => 'Buscar en el catálogo';

  @override
  String get searchHint => 'Escribe tu búsqueda...';

  @override
  String get searchButton => 'Buscar';

  @override
  String get searchHistory => '🕒 Historial';

  @override
  String get searchFavorites => '⭐ Favoritos';

  @override
  String get searchClearHistory => 'Borrar historial';

  @override
  String get searchUnsupported => 'Este catálogo no admite búsquedas.';

  @override
  String get searchPin => 'Fijar en favoritos';

  @override
  String get commonRemove => 'Quitar';

  @override
  String get searchHelpTitle => 'Panel de búsqueda';

  @override
  String get searchHelpSection => 'PANEL DE BÚSQUEDA';

  @override
  String get searchHelpFocus => 'Ir al cuadro de búsqueda';

  @override
  String get searchHelpSearch => 'Buscar con lo seleccionado';

  @override
  String get searchHelpDown => 'Pasar del cuadro de búsqueda a la lista';

  @override
  String get searchHelpUp => 'Volver de la lista al cuadro de búsqueda';

  @override
  String get searchHelpSwitch => 'Cambiar entre historial y favoritos';

  @override
  String get searchHelpDelete => 'Eliminar el elemento seleccionado';

  @override
  String get searchHelpPin => 'Fijar en favoritos (solo historial)';

  @override
  String get keyDown => 'Abajo';

  @override
  String get keyUp => 'Arriba';

  @override
  String get keyLeftRight => 'Izquierda / Derecha';

  @override
  String get detailUnknownBook => 'Libro desconocido';

  @override
  String get detailReadLibraryCopy => 'Leer la copia de la biblioteca';

  @override
  String detailNote(String notes) {
    return 'Nota: $notes';
  }

  @override
  String get detailStreamingUnavailable => 'Lectura en streaming no disponible';

  @override
  String get detailHelpTitleLibrary => 'Controles de detalles (biblioteca)';

  @override
  String get detailHelpTitleCatalog => 'Controles de detalles del cómic';

  @override
  String get detailHelpSection => 'CONTROLES DE DETALLES';

  @override
  String get detailHelpRead => 'Leer este cómic';

  @override
  String get detailHelpDownload => 'Descargar este cómic';

  @override
  String get detailHelpScroll => 'Desplazar los detalles';

  @override
  String get detailHelpPage =>
      'Desplazar una página, hasta arriba o hasta el final';

  @override
  String get detailHelpBack => 'Volver';

  @override
  String get keyPaging => 'Re Pág / Av Pág / Inicio / Fin';

  @override
  String detailFinished(int total) {
    return 'Terminado: $total páginas leídas';
  }

  @override
  String detailPageOfPercent(int current, int total, int percent) {
    return 'Página $current de $total ($percent %)';
  }

  @override
  String detailPageOf(int current, int total) {
    return 'Página $current de $total';
  }

  @override
  String detailPages(int total) {
    return '$total páginas';
  }

  @override
  String detailProgress(int percent) {
    return 'Progreso: $percent %';
  }

  @override
  String get detailShowLess => 'Mostrar menos';

  @override
  String get detailShowMore => 'Mostrar más';

  @override
  String get detailReadNow => 'Leer';

  @override
  String get detailReadAgain => 'Volver a leer';

  @override
  String get detailResume => 'Continuar';

  @override
  String get detailDownload => 'Descargar';

  @override
  String get detailBookDetails => 'Detalles del libro';

  @override
  String get detailRelated => 'Relacionados';

  @override
  String get detailPending => 'Pendiente...';

  @override
  String get detailDownloading => 'Descargando...';

  @override
  String get detailDownloaded => 'Descargado';

  @override
  String detailFailed(String error) {
    return 'Error: $error';
  }

  @override
  String get detailUnknownError => 'Error desconocido';

  @override
  String get detailRetryDownload => 'Reintentar descarga';

  @override
  String get detailFilePath => 'Ruta del archivo';

  @override
  String get detailGenre => 'Género';

  @override
  String get detailSubjects => 'Temas';

  @override
  String get detailLinks => 'Enlaces';

  @override
  String labelColon(String label) {
    return '$label:';
  }

  @override
  String get roleWriter => 'Guionista';

  @override
  String get roleAuthor => 'Autor';

  @override
  String get roleArtist => 'Dibujante';

  @override
  String get rolePenciller => 'Lápiz';

  @override
  String get roleInker => 'Entintador';

  @override
  String get roleColorist => 'Colorista';

  @override
  String get roleLetterer => 'Rotulista';

  @override
  String get roleCoverArtist => 'Portadista';

  @override
  String get roleEditor => 'Editor';

  @override
  String get roleContributor => 'Colaborador';

  @override
  String get seeAll => 'Más';

  @override
  String seeAllCount(int total) {
    return 'Más ($total)';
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
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String openInBrowser(String url) {
    return 'Abrir en el navegador: $url';
  }

  @override
  String get commonRead => 'Leer';

  @override
  String get readerResetZoom => 'Restablecer el zoom al pasar página';

  @override
  String get readerPageNumber => 'Mostrar el número de página al pasar';

  @override
  String get readerTapTurn => 'Tocar para pasar página';

  @override
  String get readerSwipeTurn => 'Deslizar para pasar página';

  @override
  String get readerTapZone => 'Ancho de las zonas táctiles';

  @override
  String get readerLastPage => 'Última página';

  @override
  String get readerFirstPage => 'Primera página';

  @override
  String get readerChooseBackground => 'Elegir color de fondo';

  @override
  String get readerOffsetSwapped => 'Desfase de doble página invertido';

  @override
  String get readerOffsetReset => 'Desfase de doble página restablecido';

  @override
  String get commonBack => 'Atrás';

  @override
  String get readerOpening => 'Abriendo…';

  @override
  String get readerSettings => 'Ajustes del lector';

  @override
  String get readerEnterFullScreen => 'Pantalla completa';

  @override
  String get readerExitFullScreen => 'Salir de pantalla completa';

  @override
  String get readerExit => 'Salir del lector';

  @override
  String get readerShowHelp => 'Mostrar ayuda';

  @override
  String get readerPageQuality => 'Calidad de página';

  @override
  String get readerQualityFast => 'Rápida';

  @override
  String get readerQualitySmooth => 'Suavizada';

  @override
  String get readerPageScaling => 'Escala de página';

  @override
  String get readerFitPage => 'Ajustar a la ventana';

  @override
  String get readerFitWidth => 'Ancho completo';

  @override
  String get readerFitHeight => 'Alto completo';

  @override
  String get readerFitOriginal => 'Tamaño original';

  @override
  String get readerFitCustom => 'Zoom personalizado';

  @override
  String get readerDisplayMode => 'Disposición de página';

  @override
  String get readerLayoutSingle => 'Página simple';

  @override
  String get readerLayoutSpread => 'Doble página';

  @override
  String get readerLayoutAuto => 'Disposición automática';

  @override
  String get readerFirstPageCover => 'La primera página es la portada';

  @override
  String get readerSwapOffset => 'Invertir desfase de doble página';

  @override
  String get readerReadingFlow => 'Sentido de lectura';

  @override
  String get readerLtr => 'De izquierda a derecha';

  @override
  String get readerRtl => 'De derecha a izquierda';

  @override
  String get readerContinuous => 'Vertical continuo';

  @override
  String get readerTurnSlide => 'Deslizar';

  @override
  String get readerTurnImmediate => 'Inmediato';

  @override
  String get readerTurnDisabled => 'Desactivado';

  @override
  String get readerBackground => 'Color de fondo';

  @override
  String get readerBgBlack => 'Negro';

  @override
  String get readerBgWhite => 'Blanco';

  @override
  String get readerBgCustom => 'Color personalizado...';

  @override
  String get readerBgMedian => 'Muestreo: mediana de los bordes';

  @override
  String get readerBgVibrant => 'Muestreo: bordes vivos';

  @override
  String get readerBgContrast => 'Muestreo: marco de contraste';

  @override
  String get readerBgSmooth => 'Muestreo: media temporal de los bordes';

  @override
  String get readerBgGradient => 'Muestreo: degradado de los 4 bordes';

  @override
  String get readerBgClean => 'Muestreo: margen limpio';

  @override
  String get readerBgVibe => 'Muestreo: ambiente sólido';

  @override
  String get readerBgVibeGradient => 'Muestreo: ambiente en degradado';

  @override
  String get readerBgTemporalVibe => 'Muestreo: ambiente temporal';

  @override
  String get readerDeYellow => 'Contraste automático (quitar amarillo)';

  @override
  String get readerExitTooltip => 'Salir del lector';

  @override
  String readerPagePlaceholder(int page) {
    return 'Página\n$page';
  }

  @override
  String get readerHelpTitle => 'Controles del lector';

  @override
  String get readerHelpNavigation => 'NAVEGACIÓN';

  @override
  String get readerHelpPanTurn => 'Desplazar o pasar página (IaD/DaI)';

  @override
  String get readerHelpPanNextPrev => 'Desplazar o página sig. / ant.';

  @override
  String get readerHelpStepPan => 'Desplazar por pasos o página sig. / ant.';

  @override
  String get readerHelpOverlays => 'Mostrar / ocultar controles';

  @override
  String get readerHelpInfo => 'Mostrar información del libro';

  @override
  String get readerHelpMenu => 'Mostrar el menú de ajustes del lector';

  @override
  String get readerHelpFirstLast => 'Primera / última página';

  @override
  String get readerHelpPrevNextBook =>
      'Libro anterior / siguiente (según el sentido)';

  @override
  String get readerHelpSwipe => 'Pasar página (arrastrar con 2 dedos o ratón)';

  @override
  String get readerHelpFullscreen => 'Pantalla completa';

  @override
  String get readerHelpZoomPan => 'ZOOM Y DESPLAZAMIENTO';

  @override
  String get readerHelpDynamicZoom => 'Zoom dinámico';

  @override
  String get readerHelpPinch => 'Zoom dinámico con el panel táctil';

  @override
  String get readerHelpStepZoom => 'Zoom por pasos';

  @override
  String get readerHelpResetZoom => 'Restablecer zoom (ajustar a la página)';

  @override
  String get readerHelpCycleZoom => 'Recorrer los niveles de zoom';

  @override
  String get readerHelpDragPan => 'Desplazar con zoom (ratón / 2 dedos)';

  @override
  String get readerHelpFlowLayout => 'SENTIDO Y DISPOSICIÓN';

  @override
  String get readerHelpCycleFlow =>
      'Cambiar sentido de lectura (IaD > DaI > continuo)';

  @override
  String get readerHelpCycleDisplay =>
      'Cambiar modo de visualización (simple > doble > auto)';

  @override
  String get readerHelpSwapOffset => 'Invertir desfase de doble página';

  @override
  String get readerHelpCycleFit =>
      'Cambiar ajuste (ventana > ancho > alto > 1:1)';

  @override
  String get readerHelpSmartScroll => 'DESPLAZAMIENTO INTELIGENTE';

  @override
  String get readerHelpFlowPan =>
      'Desplazar en el sentido de lectura y luego pasar página';

  @override
  String get readerHelpOppositePan =>
      'Desplazar en sentido contrario y luego pasar página';

  @override
  String get readerHelpBumper =>
      'En el borde de la página hace falta una segunda pulsación';

  @override
  String get keyLeftRightArrows => 'Izquierda / Derecha';

  @override
  String get keyUpDown => 'Arriba / Abajo';

  @override
  String get keyEnterReturn => 'Intro';

  @override
  String get keySwipeDrag => 'Deslizar / arrastrar';

  @override
  String get keyCtrlWheel => 'Ctrl + rueda';

  @override
  String get keyPinch => 'Pellizcar';

  @override
  String get keyDoubleClick => 'Doble clic';

  @override
  String get keyDrag => 'Arrastrar';

  @override
  String get keySpaceWheelDown => 'Espacio / rueda abajo';

  @override
  String get keyShiftSpaceUp => 'Mayús+Espacio / Arriba';

  @override
  String get keyPageEdge => 'Borde de la página';

  @override
  String get readerNextComic => 'Cómic siguiente';

  @override
  String get readerPreviousComic => 'Cómic anterior';

  @override
  String get readerNoCover => 'Sin portada';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsThemeMode => 'Tema';

  @override
  String get settingsUiScale => 'Tamaño de la interfaz';

  @override
  String get settingsSmaller => 'Más pequeño (Ctrl + -)';

  @override
  String get settingsLarger => 'Más grande (Ctrl + +)';

  @override
  String get settingsInterfaceMode => 'Interfaz';

  @override
  String get keepModeTitle => '¿Mantener esta interfaz?';

  @override
  String keepModeMessage(int seconds) {
    return 'Volviendo a TV en $seconds s.';
  }

  @override
  String get keepModeSwitchBack => 'Volver';

  @override
  String get keepModeKeep => 'Mantener';

  @override
  String settingsModeAutomatic(String mode) {
    return 'Automático ($mode)';
  }

  @override
  String get modeDesktop => 'Escritorio';

  @override
  String get modeTouch => 'Táctil';

  @override
  String get modeTv => 'TV';

  @override
  String get settingsUiSounds => 'Sonidos de la interfaz';

  @override
  String get soundOff => 'Desactivados';

  @override
  String get soundImperceptible => 'Imperceptibles';

  @override
  String get soundQuiet => 'Bajos';

  @override
  String get soundNormal => 'Normales';

  @override
  String get settingsLibraryFolder => 'Carpeta de la biblioteca';

  @override
  String get settingsAllowNonComics =>
      'Permitir descargar formatos que no son cómics (p. ej. EPUB/MOBI)';

  @override
  String get settingsDebug => 'Depuración';

  @override
  String get settingsAdvanced => 'Avanzado';

  @override
  String get settingsAlwaysCollapseMenu =>
      'Mostrar «Contraer siempre» en los menús de grupo de los catálogos';

  @override
  String get settingsDebugZoom => 'Mostrar el nivel de zoom en el lector';

  @override
  String get settingsDebugBar =>
      'Mostrar la barra de depuración en los catálogos';

  @override
  String get settingsDebugLog => 'Ver el registro reciente';

  @override
  String get settingsInputDiagnostics => 'Diagnóstico de entrada…';

  @override
  String get settingsMaintenance => 'Mantenimiento';

  @override
  String get settingsMaintenanceHint =>
      'Tareas de mantenimiento para liberar espacio o corregir la base de datos:';

  @override
  String get settingsClearImageCache => 'Vaciar caché de imágenes';

  @override
  String get settingsImageCacheCleared => '¡Caché de imágenes vaciada!';

  @override
  String get settingsClearDataCache => 'Vaciar caché de datos';

  @override
  String get settingsDataCacheCleared => '¡Caché de datos vaciada!';

  @override
  String get settingsWipeLibrary => 'Borrar la base de la biblioteca';

  @override
  String get settingsWipeLibraryMessage =>
      '¿Seguro que quieres restablecer la base de datos de la biblioteca local?\n\nAVISO: se borrará para siempre el progreso de lectura de los cómics locales. La base se reconstruirá automáticamente la próxima vez que abras la biblioteca.';

  @override
  String get settingsWipe => 'Borrar';

  @override
  String get settingsLibraryWiped =>
      'Se ha borrado la base de datos de la biblioteca local.';

  @override
  String get settingsAbout => 'Acerca de';

  @override
  String get settingsAppDescription =>
      'Un explorador, reproductor en streaming, gestor de descargas y lector de cómics para catálogos OPDS';

  @override
  String get settingsProjectHome => 'Página del proyecto en GitHub';

  @override
  String get settingsLicenses => 'Licencias de código abierto';

  @override
  String get themeLight => 'Clásico claro';

  @override
  String get themeDark => 'Clásico oscuro';

  @override
  String get themeOled => 'Negro';

  @override
  String get themeBlue => 'Azul oscuro';

  @override
  String get themeLightBlue => 'Azul claro';

  @override
  String get folderChange => 'Cambiar carpeta...';

  @override
  String get folderWhere => '¿Dónde está?';

  @override
  String get folderFilesBefore => 'La biblioteca está en la app Archivos, en';

  @override
  String get folderFilesLocation => 'En mi iPad (o iPhone) › ComicCatcher';

  @override
  String get folderFilesAfter =>
      'Los cómics que descargas se guardan ahí, y también puedes copiar los tuyos con la app Archivos.';

  @override
  String get commonOk => 'Aceptar';

  @override
  String get commonSave => 'Guardar';

  @override
  String folderUpdated(String name) {
    return 'Carpeta de la biblioteca: $name';
  }

  @override
  String get folderChoose => 'Elegir carpeta...';

  @override
  String get folderChooseHint =>
      'La biblioteca está en el almacenamiento privado de la app, al que otras apps no pueden acceder. Elige una carpeta de la que leer tus cómics; las descargas también irán ahí.';

  @override
  String get storageTitle => 'Cómics en el almacenamiento de la app';

  @override
  String storageComics(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cómics',
      one: '1 cómic',
    );
    return '$_temp0 ($size)';
  }

  @override
  String storageMessage(int count, String comics, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$comics están en el almacenamiento privado de la app, al que otras apps no pueden acceder y que se borra al desinstalar la app.\n\n¿Moverlos a $folder?',
      one:
          '$comics está en el almacenamiento privado de la app, al que otras apps no pueden acceder y que se borra al desinstalar la app.\n\n¿Moverlo a $folder?',
    );
    return '$_temp0';
  }

  @override
  String get storageMove => 'Mover';

  @override
  String get storageLeave => 'Dejar';

  @override
  String storageMoving(int done, int total) {
    return 'Moviendo $done de $total...';
  }

  @override
  String get storageDeleting => 'Eliminando...';

  @override
  String storageMoved(String comics, String folder) {
    return 'Movido: $comics a $folder';
  }

  @override
  String storageDeleted(String comics) {
    return 'Eliminado: $comics';
  }

  @override
  String storageStopped(int done, int total, String error) {
    return 'Detenido tras $done de $total: $error';
  }

  @override
  String storageLeft(int count, String size) {
    return 'Cómics que quedan en el almacenamiento de la app: $count ($size)';
  }

  @override
  String get storageMoveOrDelete => 'Mover o eliminar...';

  @override
  String get colorSelect => 'Elegir color';

  @override
  String get colorHex => 'Hex';

  @override
  String get downloadsTitle => 'Descargas';

  @override
  String get downloadsClearCompleted => 'Quitar completadas';

  @override
  String get downloadsNone => 'No hay descargas en curso';

  @override
  String get downloadsCancel => 'Cancelar descarga';

  @override
  String get downloadsRemove => 'Quitar de la lista';

  @override
  String get tvSetupTitle => 'Configurar desde otro dispositivo';

  @override
  String get tvSetupHowTo =>
      'En un teléfono u ordenador de la misma red, escanea el código o abre:';

  @override
  String get tvSetupNoNetwork =>
      'Este dispositivo no está conectado a ninguna red.';

  @override
  String get tvSetupStarting => 'Iniciando…';

  @override
  String get tvSetupAccept => 'Aceptar';

  @override
  String get tvSetupReject => 'Rechazar';

  @override
  String tvSetupAdd(String name, String url) {
    return '¿Añadir el catálogo «$name» ($url)?';
  }

  @override
  String tvSetupSave(String name) {
    return '¿Guardar los cambios de «$name»?';
  }

  @override
  String tvSetupSaveRenamed(String name, String newName) {
    return '¿Guardar los cambios de «$name» (renombrado «$newName»)?';
  }

  @override
  String tvSetupDelete(String name) {
    return '¿Eliminar el catálogo «$name»?';
  }

  @override
  String get connectionSuccess => 'CONEXIÓN CORRECTA';

  @override
  String get connectionFailed => 'ERROR DE CONEXIÓN';

  @override
  String get headerMore => 'Más';

  @override
  String get helpDefaultTitle => 'Controles';

  @override
  String get helpGlobalNavigation => 'NAVEGACIÓN GENERAL';

  @override
  String get helpJumpCatalogs => 'Ir a la lista de catálogos';

  @override
  String get helpJumpLibrary => 'Ir a la biblioteca';

  @override
  String get helpAdjustScale => 'Ajustar el tamaño de la interfaz';

  @override
  String get helpResetScale => 'Restablecer el tamaño de la interfaz';

  @override
  String get helpFullscreen => 'Pantalla completa';

  @override
  String get helpRefresh => 'Actualizar la vista';

  @override
  String get helpQuit => 'Salir de la aplicación';

  @override
  String get helpHelp => 'AYUDA';

  @override
  String get helpToggle => 'Mostrar / ocultar esta ayuda';

  @override
  String get helpClose =>
      'Haz clic en cualquier sitio o pulsa una tecla para cerrar';

  @override
  String get helpKeyboardCursor => 'CURSOR DE TECLADO';

  @override
  String get helpCursorMove =>
      'Activar el cursor y moverse por las tarjetas visibles';

  @override
  String get helpCursorOpen => 'Abrir la tarjeta seleccionada';

  @override
  String get helpCursorMenu => 'Abrir el menú de la tarjeta seleccionada';

  @override
  String get helpCursorSelect => 'Seleccionar / deseleccionar la tarjeta';

  @override
  String get helpCursorExit => 'Salir del modo cursor';

  @override
  String get helpViewControls => 'CONTROLES DE VISTA';

  @override
  String get helpToggleLabels => 'Mostrar / ocultar etiquetas';

  @override
  String get helpCardSize => 'Tarjetas más grandes / más pequeñas';

  @override
  String get helpSelectMode => 'Activar / desactivar el modo selección';

  @override
  String get helpToggleSections => 'Expandir / contraer todas las secciones';

  @override
  String get helpToggleSection => 'Expandir / contraer la sección activa';

  @override
  String get helpFollowLink =>
      'Seguir el enlace de la sección (p. ej. Ver todo)';

  @override
  String get keyCtrlArrows => 'Ctrl + flechas';

  @override
  String get keyMenu => 'Menú / Mayús+F10';

  @override
  String get keySpace => 'Espacio';

  @override
  String get keyEscMouseOther => 'Esc / ratón / otra tecla';

  @override
  String get cardLoading => 'Cargando';

  @override
  String get connectionGotIt => 'Entendido';

  @override
  String downloadStarted(String title) {
    return 'Descarga iniciada: «$title»';
  }

  @override
  String get libraryMiscGroup => 'Varios';

  @override
  String libraryMiscGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count varios',
    );
    return '$_temp0';
  }

  @override
  String setupPageApp(String device) {
    return 'ComicCatcher en $device';
  }

  @override
  String get setupPageCatalogs => 'Catálogos';

  @override
  String get setupPageNone => 'Aún no hay ninguno.';

  @override
  String get setupPageAdd => 'Añadir un catálogo';

  @override
  String setupPageAsksChange(String app) {
    return '$app pide confirmación antes de hacer cualquier cambio.';
  }

  @override
  String setupPageEditTitle(String name) {
    return 'Editar $name';
  }

  @override
  String get setupPageName => 'Nombre';

  @override
  String get setupPageAddress => 'Dirección (URL)';

  @override
  String get setupPageMethod => 'Método';

  @override
  String get setupPageAuthNone => 'Ninguno';

  @override
  String get setupPageAuthBasic => 'Usuario y contraseña';

  @override
  String get setupPageAuthToken => 'Token';

  @override
  String get setupPageAuthApiKey => 'Clave de API';

  @override
  String get setupPageUsername => 'Usuario';

  @override
  String get setupPagePassword => 'Contraseña';

  @override
  String get setupPageUnchanged => '(sin cambios)';

  @override
  String get setupPageVerify => 'Comprobar el certificado del servidor';

  @override
  String get setupPageSkip => 'Saltar la pantalla de detalles del libro';

  @override
  String get setupPagePaging => 'Paginación';

  @override
  String get setupPageScrolled => 'Desplazamiento';

  @override
  String get setupPagePaged => 'Páginas';

  @override
  String get setupPageHeaders =>
      'Cabeceras personalizadas (una «Nombre: valor» por línea)';

  @override
  String get setupPageSend => 'Enviar a ComicCatcher';

  @override
  String setupPageAsksSave(String app) {
    return '$app pide confirmación antes de guardar.';
  }

  @override
  String get setupPageBack => 'Volver a la lista';

  @override
  String get setupPageDone => 'Hecho';

  @override
  String get setupPageNotDone => 'No se ha hecho';

  @override
  String get setupPageNeedsNameUrl =>
      'Un catálogo necesita un nombre y una dirección.';

  @override
  String setupPageDeclined(String app) {
    return 'No guardado: se rechazó el cambio en $app.';
  }

  @override
  String setupPageSaved(String name) {
    return 'Guardado: «$name».';
  }

  @override
  String setupPageDeleted(String name) {
    return 'Eliminado: «$name».';
  }

  @override
  String get feedFallbackPage => 'Catálogo';

  @override
  String get feedFallbackBrowse => 'Explorar';

  @override
  String get feedFallbackPublications => 'Publicaciones';

  @override
  String get feedFallbackGroup => 'Grupo';

  @override
  String get feedFallbackUp => 'Arriba';

  @override
  String get feedFallbackUntitled => 'Sin título';

  @override
  String get feedFallbackUnknown => 'Desconocido';

  @override
  String get libraryNoSeries => 'Sin serie';

  @override
  String get libraryUnknownPublisher => 'Editorial desconocida';

  @override
  String get libraryUnknownWriter => 'Guionista desconocido';

  @override
  String get libraryUnknownArtist => 'Dibujante desconocido';

  @override
  String get libraryUnknownComic => 'Cómic desconocido';

  @override
  String get libraryScanStarting => 'Iniciando el análisis...';

  @override
  String get libraryScanDiscovering => 'Buscando archivos...';

  @override
  String libraryScanUpdated(int current, int total) {
    return '$current/$total actualizados...';
  }

  @override
  String settingsBuild(String commit) {
    return 'Compilación $commit';
  }

  @override
  String get settingsDevelopmentBuild => 'Versión de desarrollo';

  @override
  String connectionConnected(String url, int status) {
    return 'Conectado correctamente a $url.\nCódigo de estado: $status';
  }

  @override
  String connectionStatus(int status) {
    return 'El servidor respondió con el código $status';
  }

  @override
  String connectionError(String detail) {
    return 'Error: $detail';
  }

  @override
  String get connectionCloudflare =>
      'Este servidor está protegido por una comprobación de navegador de Cloudflare que las apps OPDS no pueden superar.';

  @override
  String get storageAppPrivate => 'Almacenamiento de la app (privado)';

  @override
  String get storageAppInFiles => 'Almacenamiento de la app (en Archivos)';

  @override
  String get libraryViewGrid => 'Todos los cómics';

  @override
  String get libraryViewBySeries => 'Agrupado por serie';

  @override
  String get libraryViewByPublisher => 'Agrupado por editorial';

  @override
  String get libraryViewByWriter => 'Agrupado por guionista';

  @override
  String get libraryViewByArtist => 'Agrupado por dibujante';

  @override
  String get libraryViewFiles => 'Archivos';

  @override
  String get readerSectionReading => 'Lectura';

  @override
  String get readerSectionAppearance => 'Apariencia';

  @override
  String get readerSectionPageTurning => 'Pasar páginas';

  @override
  String get viewSectionGeneral => 'General';

  @override
  String get viewSectionCards => 'Tarjetas';

  @override
  String get viewSectionCatalog => 'Este catálogo';

  @override
  String get librarySectionView => 'Vista';

  @override
  String get librarySectionSort => 'Orden';

  @override
  String get settingsSectionAppearance => 'Apariencia';

  @override
  String get settingsSectionLibrary => 'Biblioteca';

  @override
  String get settingsStartupAnimation => 'Animación de inicio';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageAutomatic => 'Automático';

  @override
  String get settingsSectionOther => 'Otros';

  @override
  String get settingsStorage => 'Almacenamiento';

  @override
  String storageUsedByApp(String size) {
    return 'Usado por la app: $size';
  }

  @override
  String storageCovers(String size) {
    return 'Miniaturas $size';
  }

  @override
  String storageDatabase(String size) {
    return 'Base de datos $size';
  }

  @override
  String storageOther(String size) {
    return 'Registro e iconos $size';
  }

  @override
  String storageLibrary(String size) {
    return 'Cómics $size';
  }

  @override
  String storageRecentlyDeleted(String size) {
    return 'Eliminado recientemente (en Archivos) $size';
  }

  @override
  String storageFreeOf(String free, String total) {
    return '$free libres de $total';
  }

  @override
  String themeServerDark(String server) {
    return '$server oscuro';
  }

  @override
  String themeServerLight(String server) {
    return '$server claro';
  }

  @override
  String libraryFolderUsage(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString archivos',
      one: '1 archivo',
    );
    return '$_temp0 · $size';
  }

  @override
  String get readerClip => 'Recortar y compartir';

  @override
  String get readerClipHint => 'Arrastra para dibujar un recuadro';

  @override
  String get readerClipConfirm => 'Recortar';

  @override
  String readerClipSize(int width, int height) {
    return '$width × $height píxeles';
  }

  @override
  String get readerClipShare => 'Compartir';

  @override
  String get readerClipCopy => 'Copiar';

  @override
  String get readerClipSave => 'Guardar como…';

  @override
  String get readerClipCopied => 'Copiada al portapapeles';

  @override
  String get readerClipCopyFailed => 'No se pudo copiar la imagen';

  @override
  String readerClipSaved(String path) {
    return 'Guardada en $path';
  }

  @override
  String get settingsStartScreen => 'Pantalla de inicio';

  @override
  String get settingsStartLastVisited => 'Última visitada';

  @override
  String get settingsStartCatalogList => 'Lista de catálogos';

  @override
  String get settingsSectionStartup => 'Inicio';

  @override
  String get catalogsImportOffer => 'Importar catálogos de ComicCatcher 0.7';

  @override
  String get catalogsImportTitle => 'Importar de ComicCatcher 0.7';

  @override
  String catalogsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catálogos',
      one: '1 catálogo',
    );
    return '$_temp0, con sus inicios de sesión y búsquedas.';
  }

  @override
  String get catalogsImportLibrary => '¿Usar su carpeta de biblioteca?';

  @override
  String get catalogsImportAction => 'Importar';

  @override
  String get uploadPageTitle => 'Añadir cómics';

  @override
  String get uploadPageChoose => 'Archivos de cómic (CBZ, CBR, CB7, CBT o PDF)';

  @override
  String get uploadPageSend => 'Enviar';

  @override
  String get uploadPageWaiting => 'En espera…';

  @override
  String uploadPageAdded(String name) {
    return 'Añadido a la biblioteca como $name';
  }

  @override
  String uploadPageNotComic(String name) {
    return '$name no es un archivo de cómic (CBZ, CBR, CB7, CBT o PDF).';
  }

  @override
  String get uploadPageFailed => 'No se pudo enviar.';

  @override
  String uploadPageNote(String app) {
    return 'Los archivos van directamente a la biblioteca de $app, mientras su pantalla para esto esté abierta.';
  }

  @override
  String get tvUploadTitle => 'Añadir cómics desde otro dispositivo';

  @override
  String get tvUploadAbout =>
      'Los archivos de cómic enviados desde esa página se añaden a la biblioteca mientras esta pantalla esté abierta.';

  @override
  String get tvUploadAdded => 'Añadidos';

  @override
  String get tvPageHttps => 'Usar conexión cifrada';

  @override
  String get tvPageUnencrypted =>
      'Sin cifrado. Los datos enviados desde esa página viajan por tu red doméstica sin cifrar.';

  @override
  String get tvPageEncrypted =>
      'Cifrado activado. La primera vez que un navegador abra esa página, mostrará un aviso sobre este dispositivo. Elige continuar (a menudo en Configuración avanzada).';

  @override
  String popoverAppliesToSelected(int count) {
    return 'Se aplica a los $count seleccionados';
  }

  @override
  String get catalogKindOpds2 => 'Catálogo OPDS 2.0';

  @override
  String get catalogKindOpds12 => 'Catálogo OPDS 1.2';

  @override
  String get catalogNeedsOpds2 => 'Requiere un catálogo OPDS 2.0';

  @override
  String get viewLayout => 'Diseño';

  @override
  String get viewLayoutCards => 'Tarjetas';

  @override
  String get viewLayoutMixed => 'Mixto';

  @override
  String get viewLayoutLists => 'Listas';

  @override
  String get viewLayoutMixedDetail =>
      'Listas para la navegación, tarjetas para los libros';
}
