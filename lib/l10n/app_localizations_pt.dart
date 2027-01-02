// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navCatalogs => 'Catálogos';

  @override
  String get navSettings => 'Configurações';

  @override
  String get commonDelete => 'Excluir';

  @override
  String get commonYes => 'Sim';

  @override
  String get commonNo => 'Não';

  @override
  String get commonDetails => 'Detalhes';

  @override
  String get commonSelect => 'Selecionar';

  @override
  String get commonMarkRead => 'Marcar como lido';

  @override
  String get commonMarkUnread => 'Marcar como não lido';

  @override
  String get commonExpandAll => 'Expandir tudo';

  @override
  String get commonCollapseAll => 'Recolher tudo';

  @override
  String get groupAlwaysCollapse => 'Recolher sempre neste catálogo';

  @override
  String get libraryTitle => 'Biblioteca';

  @override
  String get libraryHelpTitle => 'Controles da biblioteca';

  @override
  String get libraryHelpLayout => 'Alternar layout (Pastas, Agrupado, Grade)';

  @override
  String get libraryHelpBulk => 'Ação em lote (Excluir)';

  @override
  String get libraryHelpGrouping =>
      'Alternar agrupamento (Série, Editora, Roteirista, Artista)';

  @override
  String get libraryHelpMarkRead => 'Marcar seleção como lida';

  @override
  String get libraryHelpMarkUnread => 'Marcar seleção como não lida';

  @override
  String get libraryHelpEscape => 'Sair da seleção ou subir uma pasta';

  @override
  String get libraryScan => 'Escanear biblioteca';

  @override
  String get libraryViewPreferences => 'Opções de exibição';

  @override
  String get libraryDeleteSelected => 'Excluir selecionados';

  @override
  String get libraryEmpty => 'Sua biblioteca está vazia';

  @override
  String get libraryEmptyHint =>
      'Toque no ícone de escanear acima para buscar na pasta da biblioteca.';

  @override
  String libraryEmptyTvHint(String icon) {
    return 'Baixe quadrinhos dos seus catálogos configurados ou envie arquivos de um celular ou computador com o botão $icon acima.';
  }

  @override
  String libraryFolder(String path) {
    return 'Pasta: $path';
  }

  @override
  String get libraryFolderEmpty => 'Esta pasta está vazia';

  @override
  String get libraryMarkGroupRead => 'Marcar grupo como lido';

  @override
  String get libraryMarkGroupUnread => 'Marcar grupo como não lido';

  @override
  String get libraryDeleteGroup => 'Excluir grupo';

  @override
  String get libraryConfirmDeletion => 'Confirmar exclusão';

  @override
  String libraryDeleteGroupMessage(String group) {
    return 'Excluir todos os quadrinhos em \"$group\"? Os arquivos serão removidos permanentemente.';
  }

  @override
  String libraryLoadError(String error) {
    return 'Erro ao carregar a biblioteca: $error';
  }

  @override
  String get libraryScanning => 'Escaneando a biblioteca...';

  @override
  String libraryScanProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get libraryDeleteComic => 'Excluir quadrinho';

  @override
  String libraryDeleteComicMessage(String title) {
    return 'Tem certeza de que deseja excluir $title do disco e da biblioteca?';
  }

  @override
  String get libraryThisComic => 'este quadrinho';

  @override
  String get libraryShowLabels => 'Mostrar rótulos';

  @override
  String get libraryMiscGrouping => 'Agrupar avulsos';

  @override
  String get libraryFileMode => 'Arquivos';

  @override
  String get libraryGridMode => 'Todos os quadrinhos';

  @override
  String get libraryGroupMode => 'Agrupados';

  @override
  String get libraryViewMode => 'Modo de exibição';

  @override
  String get libraryCardSize => 'Tamanho dos cartões';

  @override
  String get librarySmallerCards => 'Cartões menores (Shift+Z)';

  @override
  String get libraryLargerCards => 'Cartões maiores (Z)';

  @override
  String get librarySeries => 'Série';

  @override
  String get libraryPublisher => 'Editora';

  @override
  String get libraryWriter => 'Roteirista';

  @override
  String get libraryArtist => 'Artista';

  @override
  String get libraryGroupBy => 'Agrupar por';

  @override
  String get libraryTitleLabel => 'Título';

  @override
  String get libraryLabelFocus => 'Rótulo principal';

  @override
  String get catalogLabelAsSent => 'Título do servidor';

  @override
  String get librarySortAlpha => 'A-Z';

  @override
  String get libraryDateAdded => 'Data de adição';

  @override
  String get libraryPublicationDate => 'Data de publicação';

  @override
  String get libraryLastRead => 'Última leitura';

  @override
  String get librarySortBy => 'Ordenar por';

  @override
  String get libraryAscending => 'Crescente';

  @override
  String get libraryDescending => 'Decrescente';

  @override
  String get librarySortDirection => 'Direção da ordenação';

  @override
  String get libraryBulkDelete => 'Confirmar exclusão em lote';

  @override
  String libraryBulkDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tem certeza de que deseja excluir permanentemente $count quadrinhos?',
      one: 'Tem certeza de que deseja excluir permanentemente 1 quadrinho?',
    );
    return '$_temp0\nEsta ação não pode ser desfeita e excluirá os arquivos do disco.';
  }

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonEdit => 'Editar';

  @override
  String get keyArrows => 'Setas';

  @override
  String get catalogsTitle => 'Catálogos';

  @override
  String get catalogsHelpTitle => 'Controles de seleção de catálogo';

  @override
  String get catalogsHelpSection => 'LISTA DE FEEDS';

  @override
  String get catalogsHelpNavigate => 'Navegar pelos catálogos';

  @override
  String get catalogsHelpOpen => 'Abrir o catálogo selecionado';

  @override
  String get catalogsHelpAdd => 'Adicionar um novo catálogo OPDS';

  @override
  String get catalogsAdd => 'Adicionar catálogo';

  @override
  String get catalogsEmpty => 'Nenhum catálogo adicionado ainda.';

  @override
  String get catalogsEmptyHint =>
      'Toque no botão + para adicionar um novo catálogo OPDS.';

  @override
  String catalogsEmptyTvHint(String icon) {
    return 'Adicione um catálogo de um celular ou computador com o botão $icon acima.';
  }

  @override
  String catalogsLoadError(String error) {
    return 'Erro ao carregar os catálogos: $error';
  }

  @override
  String get catalogMenuTooltip => 'Opções do catálogo';

  @override
  String get catalogAddTitle => 'Adicionar novo catálogo';

  @override
  String get catalogEditTitle => 'Editar catálogo';

  @override
  String get catalogConnection => 'Conexão';

  @override
  String get catalogName => 'Nome';

  @override
  String get catalogNameRequired => 'Digite um nome';

  @override
  String get catalogUrl => 'URL';

  @override
  String get catalogUrlRequired => 'Digite uma URL';

  @override
  String get catalogUrlInvalid => 'Digite uma URL válida';

  @override
  String get catalogAuthentication => 'Autenticação';

  @override
  String get catalogAuthNone => 'Nenhuma';

  @override
  String get catalogAuthBasic => 'Usuário / Senha';

  @override
  String get catalogAuthBearer => 'Token Bearer';

  @override
  String get catalogAuthApiKey => 'Chave de API';

  @override
  String get catalogUsername => 'Usuário';

  @override
  String get catalogPassword => 'Senha';

  @override
  String get catalogToken => 'Token';

  @override
  String get catalogVerifySsl => 'Verificar certificados SSL';

  @override
  String get catalogVerifySslHint =>
      'Desmarque se o servidor usar um certificado autoassinado ou inválido.';

  @override
  String get catalogCustomHeaders => 'Cabeçalhos personalizados';

  @override
  String get catalogCustomHeadersHint =>
      'Nome-Cabeçalho: Valor (um por linha)\nex.: User-Agent: Foliate/3.3.0';

  @override
  String get catalogTesting => 'Testando...';

  @override
  String get catalogTestConnection => 'Testar conexão';

  @override
  String get catalogBrowsing => 'Navegação';

  @override
  String get catalogPagingStyle => 'Estilo de paginação';

  @override
  String get catalogPagingScrolled => 'Contínuo / Rolagem';

  @override
  String get catalogPagingPaged => 'Navegação por páginas';

  @override
  String get catalogSkipDetail => 'Pular a tela de detalhes';

  @override
  String get catalogSave => 'Salvar catálogo';

  @override
  String get catalogDeleteTitle => 'Excluir catálogo';

  @override
  String catalogDeleteMessage(String name) {
    return 'Tem certeza de que deseja excluir o catálogo \"$name\"?';
  }

  @override
  String get commonRetry => 'Tentar novamente';

  @override
  String get commonRefresh => 'Atualizar';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get browserHelpTitle => 'Controles do navegador';

  @override
  String get browserHelpLayout => 'Alternar layout / paginação';

  @override
  String get browserHelpBulk => 'Ação em lote (Baixar)';

  @override
  String browserPosition(int item, int total, int page) {
    return 'Item $item de $total · Página $page';
  }

  @override
  String get browserFilterSort => 'Filtrar e ordenar';

  @override
  String get browserViewOptions => 'Opções de exibição';

  @override
  String get browserLoadError => 'Falha ao carregar a página do catálogo';

  @override
  String get browserNoDownloads => 'Nenhum download disponível';

  @override
  String get browserNoDownloadsMessage =>
      'Nenhum dos itens selecionados tem links de download.';

  @override
  String get browserBulkDownload => 'Confirmar download em lote';

  @override
  String browserBulkDownloadMessage(String items) {
    return 'Tem certeza de que deseja baixar $items?';
  }

  @override
  String pagingLoadingOf(int page, int total) {
    return 'Página $page (de $total)';
  }

  @override
  String pagingLoading(int page) {
    return 'Carregando página $page…';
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
  String get pagingFirst => 'Primeira página';

  @override
  String get pagingPrevious => 'Página anterior';

  @override
  String get pagingNext => 'Próxima página';

  @override
  String get pagingLast => 'Última página';

  @override
  String get feedBrowseTab => 'Navegar';

  @override
  String get feedSearchTab => 'Pesquisar';

  @override
  String get feedCloseTabs => 'Fechar pesquisa';

  @override
  String get feedControlsHelpSection => 'CONTROLES DO FEED';

  @override
  String get feedControlsHelpBrowse => 'Ir para a aba Navegar';

  @override
  String get feedControlsHelpSearch => 'Ir para a aba Pesquisar';

  @override
  String get viewCardSize => 'Tamanho dos cartões';

  @override
  String get viewDisplay => 'Exibição';

  @override
  String get viewScrolled => 'Rolagem';

  @override
  String get viewPaged => 'Paginado';

  @override
  String get viewShowLabels => 'Mostrar rótulos';

  @override
  String get viewShowPathBar => 'Mostrar barra de caminho';

  @override
  String get crumbHome => 'Início';

  @override
  String get crumbBackHome => 'Voltar ao início do catálogo';

  @override
  String get crumbJumpStart => 'Voltar ao começo';

  @override
  String get selectMode => 'Modo de seleção';

  @override
  String get searchPageTitle => 'Pesquisar no catálogo';

  @override
  String get searchHint => 'Digite a pesquisa...';

  @override
  String get searchButton => 'Pesquisar';

  @override
  String get searchHistory => '🕒 Histórico';

  @override
  String get searchFavorites => '⭐ Favoritos';

  @override
  String get searchClearHistory => 'Limpar histórico';

  @override
  String get searchUnsupported => 'Este catálogo não oferece pesquisa.';

  @override
  String get searchPin => 'Fixar nos favoritos';

  @override
  String get commonRemove => 'Remover';

  @override
  String get searchHelpTitle => 'Painel de pesquisa';

  @override
  String get searchHelpSection => 'PAINEL DE PESQUISA';

  @override
  String get searchHelpFocus => 'Focar a caixa de pesquisa';

  @override
  String get searchHelpSearch => 'Pesquisar com o selecionado';

  @override
  String get searchHelpDown => 'Da caixa de pesquisa para a lista';

  @override
  String get searchHelpUp => 'Da lista de volta à caixa de pesquisa';

  @override
  String get searchHelpSwitch => 'Alternar entre Histórico e Favoritos';

  @override
  String get searchHelpDelete => 'Excluir o item selecionado';

  @override
  String get searchHelpPin => 'Fixar nos favoritos (só Histórico)';

  @override
  String get keyDown => 'Baixo';

  @override
  String get keyUp => 'Cima';

  @override
  String get keyLeftRight => 'Esquerda / Direita';

  @override
  String get detailUnknownBook => 'Livro desconhecido';

  @override
  String get detailReadLibraryCopy => 'Ler a cópia da biblioteca';

  @override
  String detailNote(String notes) {
    return 'Nota: $notes';
  }

  @override
  String get detailStreamingUnavailable => 'Streaming de páginas indisponível';

  @override
  String get detailHelpTitleLibrary => 'Controles de detalhes da biblioteca';

  @override
  String get detailHelpTitleCatalog => 'Controles de detalhes do quadrinho';

  @override
  String get detailHelpSection => 'CONTROLES DE DETALHES';

  @override
  String get detailHelpRead => 'Ler este quadrinho';

  @override
  String get detailHelpDownload => 'Baixar este quadrinho';

  @override
  String get detailHelpScroll => 'Rolar os detalhes';

  @override
  String get detailHelpPage => 'Rolar uma página, até o topo ou o fim';

  @override
  String get detailHelpBack => 'Voltar';

  @override
  String get keyPaging => 'Page Up / Page Down / Home / End';

  @override
  String detailFinished(int total) {
    return 'Concluído: $total páginas lidas';
  }

  @override
  String detailPageOfPercent(int current, int total, int percent) {
    return 'Página $current de $total ($percent%)';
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
    return 'Progresso: $percent%';
  }

  @override
  String get detailShowLess => 'Mostrar menos';

  @override
  String get detailShowMore => 'Mostrar mais';

  @override
  String get detailReadNow => 'Ler agora';

  @override
  String get detailReadAgain => 'Ler novamente';

  @override
  String get detailResume => 'Continuar';

  @override
  String get detailDownload => 'Baixar';

  @override
  String get detailBookDetails => 'Detalhes do livro';

  @override
  String get detailRelated => 'Relacionados';

  @override
  String get detailPending => 'Pendente...';

  @override
  String get detailDownloading => 'Baixando...';

  @override
  String get detailDownloaded => 'Baixado';

  @override
  String detailFailed(String error) {
    return 'Falhou: $error';
  }

  @override
  String get detailUnknownError => 'Erro desconhecido';

  @override
  String get detailRetryDownload => 'Tentar baixar novamente';

  @override
  String get detailFilePath => 'Caminho do arquivo';

  @override
  String get detailGenre => 'Gênero';

  @override
  String get detailSubjects => 'Assuntos';

  @override
  String get detailLinks => 'Links';

  @override
  String labelColon(String label) {
    return '$label:';
  }

  @override
  String get roleWriter => 'Roteirista';

  @override
  String get roleAuthor => 'Autor';

  @override
  String get roleArtist => 'Artista';

  @override
  String get rolePenciller => 'Desenhista';

  @override
  String get roleInker => 'Arte-finalista';

  @override
  String get roleColorist => 'Colorista';

  @override
  String get roleLetterer => 'Letrista';

  @override
  String get roleCoverArtist => 'Capista';

  @override
  String get roleEditor => 'Editor';

  @override
  String get roleContributor => 'Colaborador';

  @override
  String get seeAll => 'Mais';

  @override
  String seeAllCount(int total) {
    return 'Mais ($total)';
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
    return 'Abrir no navegador: $url';
  }

  @override
  String get commonRead => 'Ler';

  @override
  String get readerResetZoom => 'Redefinir zoom ao virar a página';

  @override
  String get readerPageNumber => 'Mostrar número da página ao virar';

  @override
  String get readerTapTurn => 'Virar página com toque';

  @override
  String get readerSwipeTurn => 'Virar página deslizando';

  @override
  String get readerTapZone => 'Largura da zona de toque';

  @override
  String get readerLastPage => 'Última página';

  @override
  String get readerFirstPage => 'Primeira página';

  @override
  String get readerChooseBackground => 'Escolher cor de fundo';

  @override
  String get readerOffsetSwapped => 'Deslocamento de página dupla invertido';

  @override
  String get readerOffsetReset => 'Deslocamento de página dupla redefinido';

  @override
  String get commonBack => 'Voltar';

  @override
  String get readerOpening => 'Abrindo…';

  @override
  String get readerSettings => 'Configurações do leitor';

  @override
  String get readerEnterFullScreen => 'Tela cheia';

  @override
  String get readerExitFullScreen => 'Sair da tela cheia';

  @override
  String get readerExit => 'Sair do leitor';

  @override
  String get readerShowHelp => 'Mostrar ajuda';

  @override
  String get readerPageQuality => 'Qualidade da página';

  @override
  String get readerQualityFast => 'Rápida';

  @override
  String get readerQualitySmooth => 'Suave';

  @override
  String get readerPageScaling => 'Ajuste da página';

  @override
  String get readerFitPage => 'Ajustar à janela';

  @override
  String get readerFitWidth => 'Largura total';

  @override
  String get readerFitHeight => 'Altura total';

  @override
  String get readerFitOriginal => 'Tamanho original';

  @override
  String get readerFitCustom => 'Zoom personalizado';

  @override
  String get readerDisplayMode => 'Layout da página';

  @override
  String get readerLayoutSingle => 'Página única';

  @override
  String get readerLayoutSpread => 'Página dupla';

  @override
  String get readerLayoutAuto => 'Layout automático';

  @override
  String get readerFirstPageCover => 'A primeira página é a capa';

  @override
  String get readerSwapOffset => 'Inverter deslocamento de página dupla';

  @override
  String get readerReadingFlow => 'Sentido de leitura';

  @override
  String get readerLtr => 'Da esquerda para a direita';

  @override
  String get readerRtl => 'Da direita para a esquerda';

  @override
  String get readerContinuous => 'Vertical contínuo';

  @override
  String get readerTurnSlide => 'Deslizar';

  @override
  String get readerTurnImmediate => 'Imediato';

  @override
  String get readerTurnDisabled => 'Desativado';

  @override
  String get readerBackground => 'Cor de fundo';

  @override
  String get readerBgBlack => 'Preto';

  @override
  String get readerBgWhite => 'Branco';

  @override
  String get readerBgCustom => 'Cor personalizada...';

  @override
  String get readerBgMedian => 'Amostragem: mediana das bordas';

  @override
  String get readerBgVibrant => 'Amostragem: bordas vibrantes';

  @override
  String get readerBgContrast => 'Amostragem: moldura de contraste';

  @override
  String get readerBgSmooth => 'Amostragem: média temporal das bordas';

  @override
  String get readerBgGradient => 'Amostragem: gradiente de 4 bordas';

  @override
  String get readerBgClean => 'Amostragem: margem limpa';

  @override
  String get readerBgVibe => 'Amostragem: clima sólido';

  @override
  String get readerBgVibeGradient => 'Amostragem: clima em gradiente';

  @override
  String get readerBgTemporalVibe => 'Amostragem: clima temporal';

  @override
  String get readerDeYellow => 'Contraste automático (remover amarelado)';

  @override
  String get readerExitTooltip => 'Sair do leitor';

  @override
  String readerPagePlaceholder(int page) {
    return 'Página\n$page';
  }

  @override
  String get readerHelpTitle => 'Controles do leitor';

  @override
  String get readerHelpNavigation => 'NAVEGAÇÃO';

  @override
  String get readerHelpPanTurn => 'Mover ou virar página (EpD/DpE)';

  @override
  String get readerHelpPanNextPrev => 'Mover ou próxima / anterior';

  @override
  String get readerHelpStepPan => 'Mover em passos ou próxima / anterior';

  @override
  String get readerHelpOverlays => 'Mostrar / ocultar controles';

  @override
  String get readerHelpInfo => 'Mostrar informações do livro';

  @override
  String get readerHelpMenu => 'Mostrar configurações do leitor';

  @override
  String get readerHelpFirstLast => 'Primeira / última página';

  @override
  String get readerHelpPrevNextBook =>
      'Livro anterior / próximo (conforme o sentido)';

  @override
  String get readerHelpSwipe => 'Virar página (2 dedos ou arrastar)';

  @override
  String get readerHelpFullscreen => 'Alternar tela cheia';

  @override
  String get readerHelpZoomPan => 'ZOOM E MOVIMENTO';

  @override
  String get readerHelpDynamicZoom => 'Zoom dinâmico';

  @override
  String get readerHelpPinch => 'Zoom dinâmico no trackpad';

  @override
  String get readerHelpStepZoom => 'Zoom em passos';

  @override
  String get readerHelpResetZoom => 'Redefinir zoom (ajustar página)';

  @override
  String get readerHelpCycleZoom => 'Alternar níveis de zoom';

  @override
  String get readerHelpDragPan => 'Mover com zoom (mouse/2 dedos)';

  @override
  String get readerHelpFlowLayout => 'SENTIDO E LAYOUT';

  @override
  String get readerHelpCycleFlow => 'Alternar sentido (EpD > DpE > Cont)';

  @override
  String get readerHelpCycleDisplay => 'Alternar layout (Única > Dupla > Auto)';

  @override
  String get readerHelpSwapOffset => 'Inverter deslocamento de página dupla';

  @override
  String get readerHelpCycleFit =>
      'Alternar ajuste (Ajustar > Largura > Altura > 1:1)';

  @override
  String get readerHelpSmartScroll => 'ROLAGEM INTELIGENTE';

  @override
  String get readerHelpFlowPan => 'Mover no sentido de leitura, depois virar';

  @override
  String get readerHelpOppositePan => 'Mover contra o sentido, depois virar';

  @override
  String get readerHelpBumper => 'Na borda é preciso pressionar de novo';

  @override
  String get keyLeftRightArrows => 'Esquerda / Direita';

  @override
  String get keyUpDown => 'Cima / Baixo';

  @override
  String get keyEnterReturn => 'Enter';

  @override
  String get keySwipeDrag => 'Deslizar / Arrastar';

  @override
  String get keyCtrlWheel => 'Ctrl + roda';

  @override
  String get keyPinch => 'Pinça';

  @override
  String get keyDoubleClick => 'Clique duplo';

  @override
  String get keyDrag => 'Arrastar';

  @override
  String get keySpaceWheelDown => 'Espaço / roda para baixo';

  @override
  String get keyShiftSpaceUp => 'Shift+Espaço / Cima';

  @override
  String get keyPageEdge => 'Borda da página';

  @override
  String get readerNextComic => 'Próximo quadrinho';

  @override
  String get readerPreviousComic => 'Quadrinho anterior';

  @override
  String get readerNoCover => 'Sem capa';

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get settingsThemeMode => 'Tema';

  @override
  String get settingsUiScale => 'Escala da interface';

  @override
  String get settingsSmaller => 'Menor (Ctrl + -)';

  @override
  String get settingsLarger => 'Maior (Ctrl + +)';

  @override
  String get settingsInterfaceMode => 'Interface';

  @override
  String get keepModeTitle => 'Manter esta interface?';

  @override
  String keepModeMessage(int seconds) {
    return 'Voltando para TV em $seconds s.';
  }

  @override
  String get keepModeSwitchBack => 'Voltar';

  @override
  String get keepModeKeep => 'Manter';

  @override
  String settingsModeAutomatic(String mode) {
    return 'Automática ($mode)';
  }

  @override
  String get modeDesktop => 'Desktop';

  @override
  String get modeTouch => 'Toque';

  @override
  String get modeTv => 'TV';

  @override
  String get settingsUiSounds => 'Sons da interface';

  @override
  String get soundOff => 'Desligados';

  @override
  String get soundImperceptible => 'Imperceptíveis';

  @override
  String get soundQuiet => 'Baixos';

  @override
  String get soundNormal => 'Normais';

  @override
  String get settingsLibraryFolder => 'Pasta da biblioteca';

  @override
  String get settingsAllowNonComics =>
      'Permitir baixar formatos que não são quadrinhos (ex.: EPUB/MOBI)';

  @override
  String get settingsDebug => 'Depuração';

  @override
  String get settingsAdvanced => 'Avançado';

  @override
  String get settingsAlwaysCollapseMenu =>
      'Mostrar «Recolher sempre» nos menus de grupo dos catálogos';

  @override
  String get settingsDebugZoom => 'Mostrar nível de zoom no leitor';

  @override
  String get settingsDebugBar => 'Mostrar barra de depuração nos catálogos';

  @override
  String get settingsDebugLog => 'Ver log recente';

  @override
  String get settingsInputDiagnostics => 'Diagnóstico de entrada…';

  @override
  String get settingsMaintenance => 'Manutenção';

  @override
  String get settingsMaintenanceHint =>
      'Tarefas de manutenção para liberar espaço ou corrigir o banco de dados:';

  @override
  String get settingsClearImageCache => 'Limpar cache de imagens';

  @override
  String get settingsImageCacheCleared => 'Cache de imagens limpo!';

  @override
  String get settingsClearDataCache => 'Limpar cache de dados';

  @override
  String get settingsDataCacheCleared => 'Cache de dados limpo!';

  @override
  String get settingsWipeLibrary => 'Apagar banco de dados da biblioteca';

  @override
  String get settingsWipeLibraryMessage =>
      'Tem certeza de que deseja redefinir o banco de dados local da biblioteca?\n\nATENÇÃO: todo o progresso de leitura dos quadrinhos locais será apagado permanentemente. O banco de dados será recriado automaticamente na próxima vez que você abrir a Biblioteca.';

  @override
  String get settingsWipe => 'Apagar';

  @override
  String get settingsLibraryWiped =>
      'O banco de dados local da biblioteca foi apagado.';

  @override
  String get settingsAbout => 'Sobre';

  @override
  String get settingsAppDescription =>
      'Navegador, streamer, downloader e leitor de quadrinhos para catálogos OPDS';

  @override
  String get settingsProjectHome => 'Página do projeto no GitHub';

  @override
  String get settingsLicenses => 'Licenças de código aberto';

  @override
  String get themeLight => 'Clássico claro';

  @override
  String get themeDark => 'Clássico escuro';

  @override
  String get themeOled => 'Preto';

  @override
  String get themeBlue => 'Azul escuro';

  @override
  String get themeLightBlue => 'Azul claro';

  @override
  String get folderChange => 'Alterar pasta...';

  @override
  String get folderWhere => 'Onde fica?';

  @override
  String get folderFilesBefore => 'A biblioteca fica no app Arquivos, em';

  @override
  String get folderFilesLocation => 'No Meu iPad (ou iPhone) › ComicCatcher';

  @override
  String get folderFilesAfter =>
      'Os quadrinhos baixados são salvos lá, e você também pode copiar os seus pelo app Arquivos.';

  @override
  String get commonOk => 'OK';

  @override
  String get commonSave => 'Salvar';

  @override
  String folderUpdated(String name) {
    return 'Pasta da biblioteca alterada para: $name';
  }

  @override
  String get folderChoose => 'Escolher pasta...';

  @override
  String get folderChooseHint =>
      'A biblioteca está no armazenamento privado do app, que outros apps não acessam. Escolha uma pasta para ler seus quadrinhos; os downloads também irão para lá.';

  @override
  String get storageTitle => 'Quadrinhos no armazenamento do app';

  @override
  String storageComics(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count quadrinhos',
      one: '1 quadrinho',
    );
    return '$_temp0 ($size)';
  }

  @override
  String storageMessage(int count, String comics, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$comics estão no armazenamento privado do app, que outros apps não acessam e que é apagado quando o app é desinstalado.\n\nMovê-los para $folder?',
      one:
          '$comics está no armazenamento privado do app, que outros apps não acessam e que é apagado quando o app é desinstalado.\n\nMovê-lo para $folder?',
    );
    return '$_temp0';
  }

  @override
  String get storageMove => 'Mover';

  @override
  String get storageLeave => 'Deixar';

  @override
  String storageMoving(int done, int total) {
    return 'Movendo $done de $total...';
  }

  @override
  String get storageDeleting => 'Excluindo...';

  @override
  String storageMoved(String comics, String folder) {
    return '$comics movidos para $folder';
  }

  @override
  String storageDeleted(String comics) {
    return '$comics excluídos';
  }

  @override
  String storageStopped(int done, int total, String error) {
    return 'Interrompido após $done de $total: $error';
  }

  @override
  String storageLeft(int count, String size) {
    return 'Quadrinhos que ficaram no armazenamento do app: $count ($size)';
  }

  @override
  String get storageMoveOrDelete => 'Mover ou excluir...';

  @override
  String get colorSelect => 'Escolher cor';

  @override
  String get colorHex => 'Hex';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String get downloadsClearCompleted => 'Limpar concluídos';

  @override
  String get downloadsNone => 'Nenhum download ativo';

  @override
  String get downloadsCancel => 'Cancelar download';

  @override
  String get downloadsRemove => 'Remover da lista';

  @override
  String get tvSetupTitle => 'Configurar de outro dispositivo';

  @override
  String get tvSetupHowTo =>
      'Em um celular ou computador na mesma rede, escaneie o código ou abra:';

  @override
  String get tvSetupNoNetwork => 'Este dispositivo não está em uma rede.';

  @override
  String get tvSetupStarting => 'Iniciando…';

  @override
  String get tvSetupAccept => 'Aceitar';

  @override
  String get tvSetupReject => 'Recusar';

  @override
  String tvSetupAdd(String name, String url) {
    return 'Adicionar o catálogo \"$name\" ($url)?';
  }

  @override
  String tvSetupSave(String name) {
    return 'Salvar as alterações em \"$name\"?';
  }

  @override
  String tvSetupSaveRenamed(String name, String newName) {
    return 'Salvar as alterações em \"$name\" (renomeado para \"$newName\")?';
  }

  @override
  String tvSetupDelete(String name) {
    return 'Excluir o catálogo \"$name\"?';
  }

  @override
  String get connectionSuccess => 'SUCESSO';

  @override
  String get connectionFailed => 'FALHA NA CONEXÃO';

  @override
  String get headerMore => 'Mais';

  @override
  String get helpDefaultTitle => 'Controles';

  @override
  String get helpGlobalNavigation => 'NAVEGAÇÃO GERAL';

  @override
  String get helpJumpCatalogs => 'Ir para a lista de catálogos';

  @override
  String get helpJumpLibrary => 'Ir para a biblioteca';

  @override
  String get helpAdjustScale => 'Ajustar a escala da interface';

  @override
  String get helpResetScale => 'Redefinir a escala da interface';

  @override
  String get helpFullscreen => 'Alternar tela cheia';

  @override
  String get helpRefresh => 'Atualizar a visualização atual';

  @override
  String get helpQuit => 'Sair do aplicativo';

  @override
  String get helpHelp => 'AJUDA';

  @override
  String get helpToggle => 'Mostrar / ocultar esta ajuda';

  @override
  String get helpClose =>
      'Clique em qualquer lugar ou pressione uma tecla para fechar';

  @override
  String get helpKeyboardCursor => 'CURSOR DO TECLADO';

  @override
  String get helpCursorMove =>
      'Ativar o cursor e mover entre os cartões visíveis';

  @override
  String get helpCursorOpen => 'Abrir o cartão selecionado';

  @override
  String get helpCursorMenu => 'Abrir o menu do cartão selecionado';

  @override
  String get helpCursorSelect => 'Marcar / desmarcar o cartão';

  @override
  String get helpCursorExit => 'Sair do modo cursor';

  @override
  String get helpViewControls => 'CONTROLES DE EXIBIÇÃO';

  @override
  String get helpToggleLabels => 'Mostrar / ocultar rótulos';

  @override
  String get helpCardSize => 'Cartões maiores / menores';

  @override
  String get helpSelectMode => 'Ativar / desativar seleção em lote';

  @override
  String get helpToggleSections => 'Expandir / recolher todas as seções';

  @override
  String get helpToggleSection => 'Expandir / recolher a seção ativa';

  @override
  String get helpFollowLink => 'Abrir o link da seção (ex.: Ver tudo)';

  @override
  String get keyCtrlArrows => 'Ctrl + setas';

  @override
  String get keyMenu => 'Menu / Shift+F10';

  @override
  String get keySpace => 'Espaço';

  @override
  String get keyEscMouseOther => 'Esc / mouse / outra tecla';

  @override
  String get cardLoading => 'Carregando';

  @override
  String get connectionGotIt => 'Entendi';

  @override
  String downloadStarted(String title) {
    return 'Download de \"$title\" iniciado';
  }

  @override
  String get libraryMiscGroup => 'Diversos';

  @override
  String libraryMiscGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count diversos',
    );
    return '$_temp0';
  }

  @override
  String setupPageApp(String device) {
    return 'ComicCatcher em $device';
  }

  @override
  String get setupPageCatalogs => 'Catálogos';

  @override
  String get setupPageNone => 'Nenhum ainda.';

  @override
  String get setupPageAdd => 'Adicionar um catálogo';

  @override
  String setupPageAsksChange(String app) {
    return '$app pede confirmação antes de qualquer alteração.';
  }

  @override
  String setupPageEditTitle(String name) {
    return 'Editar $name';
  }

  @override
  String get setupPageName => 'Nome';

  @override
  String get setupPageAddress => 'Endereço (URL)';

  @override
  String get setupPageMethod => 'Método';

  @override
  String get setupPageAuthNone => 'Nenhum';

  @override
  String get setupPageAuthBasic => 'Usuário e senha';

  @override
  String get setupPageAuthToken => 'Token';

  @override
  String get setupPageAuthApiKey => 'Chave de API';

  @override
  String get setupPageUsername => 'Usuário';

  @override
  String get setupPagePassword => 'Senha';

  @override
  String get setupPageUnchanged => '(sem alteração)';

  @override
  String get setupPageVerify => 'Verificar o certificado do servidor';

  @override
  String get setupPageSkip => 'Pular a tela de detalhes';

  @override
  String get setupPagePaging => 'Paginação';

  @override
  String get setupPageScrolled => 'Rolagem';

  @override
  String get setupPagePaged => 'Paginado';

  @override
  String get setupPageHeaders =>
      'Cabeçalhos personalizados (um \"Nome: valor\" por linha)';

  @override
  String get setupPageSend => 'Enviar para o ComicCatcher';

  @override
  String setupPageAsksSave(String app) {
    return '$app pede confirmação antes de salvar.';
  }

  @override
  String get setupPageBack => 'Voltar à lista';

  @override
  String get setupPageDone => 'Feito';

  @override
  String get setupPageNotDone => 'Não feito';

  @override
  String get setupPageNeedsNameUrl => 'Um catálogo precisa de nome e endereço.';

  @override
  String setupPageDeclined(String app) {
    return 'Não salvo: a alteração foi recusada no $app.';
  }

  @override
  String setupPageSaved(String name) {
    return 'Salvo: \"$name\".';
  }

  @override
  String setupPageDeleted(String name) {
    return 'Excluído: \"$name\".';
  }

  @override
  String get feedFallbackPage => 'Feed';

  @override
  String get feedFallbackBrowse => 'Navegar';

  @override
  String get feedFallbackPublications => 'Publicações';

  @override
  String get feedFallbackGroup => 'Grupo';

  @override
  String get feedFallbackUp => 'Acima';

  @override
  String get feedFallbackUntitled => 'Sem título';

  @override
  String get feedFallbackUnknown => 'Desconhecido';

  @override
  String get libraryNoSeries => 'Volume único';

  @override
  String get libraryUnknownPublisher => 'Editora desconhecida';

  @override
  String get libraryUnknownWriter => 'Roteirista desconhecido';

  @override
  String get libraryUnknownArtist => 'Artista desconhecido';

  @override
  String get libraryUnknownComic => 'Quadrinho desconhecido';

  @override
  String get libraryScanStarting => 'Iniciando a varredura...';

  @override
  String get libraryScanDiscovering => 'Procurando arquivos...';

  @override
  String libraryScanUpdated(int current, int total) {
    return 'Atualizados $current/$total...';
  }

  @override
  String settingsBuild(String commit) {
    return 'Build $commit';
  }

  @override
  String get settingsDevelopmentBuild => 'Build de desenvolvimento';

  @override
  String connectionConnected(String url, int status) {
    return 'Conectado com sucesso a $url.\nCódigo de status: $status';
  }

  @override
  String connectionStatus(int status) {
    return 'O servidor retornou o status $status';
  }

  @override
  String connectionError(String detail) {
    return 'Erro: $detail';
  }

  @override
  String get connectionCloudflare =>
      'Este servidor é protegido por uma verificação de navegador da Cloudflare que apps OPDS não conseguem passar.';

  @override
  String get storageAppPrivate => 'Armazenamento do app (privado)';

  @override
  String get storageAppInFiles => 'Armazenamento do app (no Arquivos)';

  @override
  String get libraryViewGrid => 'Todos os quadrinhos';

  @override
  String get libraryViewBySeries => 'Agrupados por série';

  @override
  String get libraryViewByPublisher => 'Agrupados por editora';

  @override
  String get libraryViewByWriter => 'Agrupados por roteirista';

  @override
  String get libraryViewByArtist => 'Agrupados por artista';

  @override
  String get libraryViewFiles => 'Arquivos';

  @override
  String get readerSectionReading => 'Leitura';

  @override
  String get readerSectionAppearance => 'Aparência';

  @override
  String get readerSectionPageTurning => 'Virada de página';

  @override
  String get viewSectionGeneral => 'Geral';

  @override
  String get viewSectionCards => 'Cartões';

  @override
  String get viewSectionCatalog => 'Este catálogo';

  @override
  String get librarySectionView => 'Exibição';

  @override
  String get librarySectionSort => 'Ordenação';

  @override
  String get settingsSectionAppearance => 'Aparência';

  @override
  String get settingsSectionLibrary => 'Biblioteca';

  @override
  String get settingsStartupAnimation => 'Animação de abertura';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageAutomatic => 'Automático';

  @override
  String get settingsSectionOther => 'Outros';

  @override
  String get settingsStorage => 'Armazenamento';

  @override
  String storageUsedByApp(String size) {
    return 'Usado pelo app: $size';
  }

  @override
  String storageCovers(String size) {
    return 'Miniaturas $size';
  }

  @override
  String storageDatabase(String size) {
    return 'Banco de dados $size';
  }

  @override
  String storageOther(String size) {
    return 'Log e ícones $size';
  }

  @override
  String storageLibrary(String size) {
    return 'Quadrinhos $size';
  }

  @override
  String storageRecentlyDeleted(String size) {
    return 'Apagados Recentemente (no Arquivos) $size';
  }

  @override
  String storageFreeOf(String free, String total) {
    return '$free livres de $total';
  }

  @override
  String themeServerDark(String server) {
    return '$server escuro';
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
      other: '$countString arquivos',
      one: '1 arquivo',
    );
    return '$_temp0 · $size';
  }

  @override
  String get readerClip => 'Recortar e compartilhar';

  @override
  String get readerClipHint => 'Arraste para desenhar um quadro';

  @override
  String get readerClipConfirm => 'Recortar';

  @override
  String readerClipSize(int width, int height) {
    return '$width × $height pixels';
  }

  @override
  String get readerClipShare => 'Compartilhar';

  @override
  String get readerClipCopy => 'Copiar';

  @override
  String get readerClipSave => 'Salvar como…';

  @override
  String get readerClipCopied => 'Copiada para a área de transferência';

  @override
  String get readerClipCopyFailed => 'Não foi possível copiar a imagem';

  @override
  String readerClipSaved(String path) {
    return 'Salva em $path';
  }

  @override
  String get settingsStartScreen => 'Tela inicial';

  @override
  String get settingsStartLastVisited => 'Última visitada';

  @override
  String get settingsStartCatalogList => 'Lista de catálogos';

  @override
  String get settingsSectionStartup => 'Inicialização';

  @override
  String get catalogsImportOffer => 'Importar catálogos do ComicCatcher 0.7';

  @override
  String get catalogsImportTitle => 'Importar do ComicCatcher 0.7';

  @override
  String catalogsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catálogos',
      one: '1 catálogo',
    );
    return '$_temp0, com seus logins e buscas.';
  }

  @override
  String get catalogsImportLibrary => 'Usar a pasta da biblioteca dele?';

  @override
  String get catalogsImportAction => 'Importar';

  @override
  String get uploadPageTitle => 'Adicionar quadrinhos';

  @override
  String get uploadPageChoose =>
      'Arquivos de quadrinhos (CBZ, CBR, CB7, CBT ou PDF)';

  @override
  String get uploadPageSend => 'Enviar';

  @override
  String get uploadPageWaiting => 'Aguardando…';

  @override
  String uploadPageAdded(String name) {
    return 'Adicionado à biblioteca como $name';
  }

  @override
  String uploadPageNotComic(String name) {
    return '$name não é um arquivo de quadrinhos (CBZ, CBR, CB7, CBT ou PDF).';
  }

  @override
  String get uploadPageFailed => 'Não foi possível enviar.';

  @override
  String uploadPageNote(String app) {
    return 'Os arquivos vão direto para a biblioteca de $app, enquanto a tela para isso estiver aberta.';
  }

  @override
  String get tvUploadTitle => 'Adicionar quadrinhos de outro dispositivo';

  @override
  String get tvUploadAbout =>
      'Os arquivos de quadrinhos enviados por essa página são adicionados à biblioteca enquanto esta tela estiver aberta.';

  @override
  String get tvUploadAdded => 'Adicionados';

  @override
  String get tvPageHttps => 'Usar conexão criptografada';

  @override
  String get tvPageUnencrypted =>
      'Sem criptografia. Os dados enviados por essa página passam pela sua rede doméstica sem criptografia.';

  @override
  String get tvPageEncrypted =>
      'Criptografia ativada. Na primeira vez que um navegador abrir essa página, ele mostrará um aviso sobre este dispositivo. Escolha continuar (muitas vezes em Avançado).';

  @override
  String popoverAppliesToSelected(int count) {
    return 'Aplica-se aos $count selecionados';
  }

  @override
  String get catalogKindOpds2 => 'Catálogo OPDS 2.0';

  @override
  String get catalogKindOpds12 => 'Catálogo OPDS 1.2';

  @override
  String get catalogNeedsOpds2 => 'Requer um catálogo OPDS 2.0';

  @override
  String get viewLayout => 'Layout';

  @override
  String get viewLayoutCards => 'Cartões';

  @override
  String get viewLayoutMixed => 'Misto';

  @override
  String get viewLayoutLists => 'Listas';

  @override
  String get viewLayoutMixedDetail =>
      'Listas para a navegação, cartões para os livros';
}
