// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get navLibrary => 'Bibliothèque';

  @override
  String get navCatalogs => 'Catalogues';

  @override
  String get navSettings => 'Réglages';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonYes => 'Oui';

  @override
  String get commonNo => 'Non';

  @override
  String get commonDetails => 'Détails';

  @override
  String get commonSelect => 'Sélectionner';

  @override
  String get commonMarkRead => 'Marquer comme lu';

  @override
  String get commonMarkUnread => 'Marquer comme non lu';

  @override
  String get commonExpandAll => 'Tout déplier';

  @override
  String get commonCollapseAll => 'Tout replier';

  @override
  String get groupAlwaysCollapse => 'Toujours replier dans ce catalogue';

  @override
  String get libraryTitle => 'Bibliothèque';

  @override
  String get libraryHelpTitle => 'Commandes de la bibliothèque';

  @override
  String get libraryHelpLayout =>
      'Changer de disposition (dossiers, groupes, grille)';

  @override
  String get libraryHelpBulk => 'Action groupée (supprimer)';

  @override
  String get libraryHelpGrouping =>
      'Changer de regroupement (série, éditeur, scénariste, dessinateur)';

  @override
  String get libraryHelpMarkRead => 'Marquer la sélection comme lue';

  @override
  String get libraryHelpMarkUnread => 'Marquer la sélection comme non lue';

  @override
  String get libraryHelpEscape =>
      'Quitter la sélection, ou remonter d\'un dossier';

  @override
  String get libraryScan => 'Analyser la bibliothèque';

  @override
  String get libraryViewPreferences => 'Options d\'affichage';

  @override
  String get libraryDeleteSelected => 'Supprimer la sélection';

  @override
  String get libraryEmpty => 'Votre bibliothèque est vide';

  @override
  String get libraryEmptyHint =>
      'Touchez l\'icône d\'analyse ci-dessus pour parcourir le dossier de votre bibliothèque.';

  @override
  String libraryEmptyTvHint(String icon) {
    return 'Téléchargez des bandes dessinées depuis vos catalogues configurés, ou envoyez des fichiers depuis un téléphone ou un ordinateur avec le bouton $icon ci-dessus.';
  }

  @override
  String libraryFolder(String path) {
    return 'Dossier : $path';
  }

  @override
  String get libraryFolderEmpty => 'Ce dossier est vide';

  @override
  String get libraryMarkGroupRead => 'Marquer le groupe comme lu';

  @override
  String get libraryMarkGroupUnread => 'Marquer le groupe comme non lu';

  @override
  String get libraryDeleteGroup => 'Supprimer le groupe';

  @override
  String get libraryConfirmDeletion => 'Confirmer la suppression';

  @override
  String libraryDeleteGroupMessage(String group) {
    return 'Supprimer toutes les BD de « $group » ? Les fichiers seront définitivement effacés.';
  }

  @override
  String libraryLoadError(String error) {
    return 'Erreur de chargement de la bibliothèque : $error';
  }

  @override
  String get libraryScanning => 'Analyse de la bibliothèque...';

  @override
  String libraryScanProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get libraryDeleteComic => 'Supprimer la BD';

  @override
  String libraryDeleteComicMessage(String title) {
    return 'Voulez-vous vraiment supprimer $title du disque et de la bibliothèque ?';
  }

  @override
  String get libraryThisComic => 'cette BD';

  @override
  String get libraryShowLabels => 'Afficher les libellés';

  @override
  String get libraryMiscGrouping => 'Groupe Divers';

  @override
  String get libraryFileMode => 'Dossiers';

  @override
  String get libraryGridMode => 'Toutes les BD';

  @override
  String get libraryGroupMode => 'Regroupé';

  @override
  String get libraryViewMode => 'Mode d\'affichage';

  @override
  String get libraryCardSize => 'Taille des cartes';

  @override
  String get librarySmallerCards => 'Cartes plus petites (Maj+Z)';

  @override
  String get libraryLargerCards => 'Cartes plus grandes (Z)';

  @override
  String get librarySeries => 'Série';

  @override
  String get libraryPublisher => 'Éditeur';

  @override
  String get libraryWriter => 'Scénariste';

  @override
  String get libraryArtist => 'Dessinateur';

  @override
  String get libraryGroupBy => 'Regrouper par';

  @override
  String get libraryTitleLabel => 'Titre';

  @override
  String get libraryLabelFocus => 'Libellé affiché';

  @override
  String get catalogLabelAsSent => 'Titre du serveur';

  @override
  String get librarySortAlpha => 'A-Z';

  @override
  String get libraryDateAdded => 'Date d\'ajout';

  @override
  String get libraryPublicationDate => 'Date de parution';

  @override
  String get libraryLastRead => 'Dernière lecture';

  @override
  String get librarySortBy => 'Trier par';

  @override
  String get libraryAscending => 'Croissant';

  @override
  String get libraryDescending => 'Décroissant';

  @override
  String get librarySortDirection => 'Ordre de tri';

  @override
  String get libraryBulkDelete => 'Confirmer la suppression groupée';

  @override
  String libraryBulkDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voulez-vous vraiment supprimer définitivement $count BD ?',
      one: 'Voulez-vous vraiment supprimer définitivement $count BD ?',
    );
    return '$_temp0\nCette action est irréversible et effacera les fichiers de votre disque.';
  }

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonEdit => 'Modifier';

  @override
  String get keyArrows => 'Flèches';

  @override
  String get catalogsTitle => 'Catalogues';

  @override
  String get catalogsHelpTitle => 'Commandes de la liste des catalogues';

  @override
  String get catalogsHelpSection => 'LISTE DES CATALOGUES';

  @override
  String get catalogsHelpNavigate => 'Parcourir les catalogues';

  @override
  String get catalogsHelpOpen => 'Ouvrir le catalogue sélectionné';

  @override
  String get catalogsHelpAdd => 'Ajouter un catalogue OPDS';

  @override
  String get catalogsAdd => 'Ajouter le catalogue';

  @override
  String get catalogsEmpty => 'Aucun catalogue pour l\'instant.';

  @override
  String get catalogsEmptyHint =>
      'Touchez le bouton + pour ajouter un catalogue OPDS.';

  @override
  String catalogsEmptyTvHint(String icon) {
    return 'Ajoutez un catalogue depuis un téléphone ou un ordinateur avec le bouton $icon ci-dessus.';
  }

  @override
  String catalogsLoadError(String error) {
    return 'Erreur de chargement des catalogues : $error';
  }

  @override
  String get catalogMenuTooltip => 'Options du catalogue';

  @override
  String get catalogAddTitle => 'Nouveau catalogue';

  @override
  String get catalogEditTitle => 'Modifier le catalogue';

  @override
  String get catalogConnection => 'Connexion';

  @override
  String get catalogName => 'Nom';

  @override
  String get catalogNameRequired => 'Veuillez saisir un nom';

  @override
  String get catalogUrl => 'URL';

  @override
  String get catalogUrlRequired => 'Veuillez saisir une URL';

  @override
  String get catalogUrlInvalid => 'Veuillez saisir une URL valide';

  @override
  String get catalogAuthentication => 'Authentification';

  @override
  String get catalogAuthNone => 'Aucune';

  @override
  String get catalogAuthBasic => 'Nom d\'utilisateur / mot de passe';

  @override
  String get catalogAuthBearer => 'Jeton (Bearer)';

  @override
  String get catalogAuthApiKey => 'Clé d\'API';

  @override
  String get catalogUsername => 'Nom d\'utilisateur';

  @override
  String get catalogPassword => 'Mot de passe';

  @override
  String get catalogToken => 'Jeton';

  @override
  String get catalogVerifySsl => 'Vérifier les certificats SSL';

  @override
  String get catalogVerifySslHint =>
      'Décochez si le serveur utilise un certificat auto-signé ou non valide.';

  @override
  String get catalogCustomHeaders => 'En-têtes personnalisés';

  @override
  String get catalogCustomHeadersHint =>
      'Header-Name: Value (un par ligne)\np. ex. User-Agent: Foliate/3.3.0';

  @override
  String get catalogTesting => 'Test en cours...';

  @override
  String get catalogTestConnection => 'Tester la connexion';

  @override
  String get catalogBrowsing => 'Navigation';

  @override
  String get catalogPagingStyle => 'Pagination';

  @override
  String get catalogPagingScrolled => 'Continue (défilement)';

  @override
  String get catalogPagingPaged => 'Page par page';

  @override
  String get catalogSkipDetail => 'Passer l\'écran de détails du livre';

  @override
  String get catalogSave => 'Enregistrer le catalogue';

  @override
  String get catalogDeleteTitle => 'Supprimer le catalogue';

  @override
  String catalogDeleteMessage(String name) {
    return 'Voulez-vous vraiment supprimer le catalogue « $name » ?';
  }

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonRefresh => 'Actualiser';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments',
      one: '$count élément',
    );
    return '$_temp0';
  }

  @override
  String get browserHelpTitle => 'Commandes du navigateur';

  @override
  String get browserHelpLayout => 'Changer de disposition / de pagination';

  @override
  String get browserHelpBulk => 'Action groupée (télécharger)';

  @override
  String browserPosition(int item, int total, int page) {
    return 'Élément $item sur $total · Page $page';
  }

  @override
  String get browserFilterSort => 'Filtrer et trier';

  @override
  String get browserViewOptions => 'Options d\'affichage';

  @override
  String get browserLoadError => 'Impossible de charger la page du catalogue';

  @override
  String get browserNoDownloads => 'Aucun téléchargement possible';

  @override
  String get browserNoDownloadsMessage =>
      'Aucun des éléments sélectionnés n\'a de lien de téléchargement.';

  @override
  String get browserBulkDownload => 'Confirmer le téléchargement groupé';

  @override
  String browserBulkDownloadMessage(String items) {
    return 'Voulez-vous vraiment télécharger $items ?';
  }

  @override
  String pagingLoadingOf(int page, int total) {
    return 'Page $page (sur $total)';
  }

  @override
  String pagingLoading(int page) {
    return 'Chargement de la page $page…';
  }

  @override
  String pagingPageOf(int page, int total) {
    return 'Page $page sur $total';
  }

  @override
  String pagingPage(int page) {
    return 'Page $page';
  }

  @override
  String get pagingFirst => 'Première page';

  @override
  String get pagingPrevious => 'Page précédente';

  @override
  String get pagingNext => 'Page suivante';

  @override
  String get pagingLast => 'Dernière page';

  @override
  String get feedBrowseTab => 'Parcourir';

  @override
  String get feedSearchTab => 'Rechercher';

  @override
  String get feedCloseTabs => 'Fermer la recherche';

  @override
  String get feedControlsHelpSection => 'COMMANDES DU CATALOGUE';

  @override
  String get feedControlsHelpBrowse => 'Aller à l\'onglet Parcourir';

  @override
  String get feedControlsHelpSearch => 'Aller à l\'onglet Rechercher';

  @override
  String get viewCardSize => 'Taille des cartes';

  @override
  String get viewDisplay => 'Affichage';

  @override
  String get viewScrolled => 'Défilement';

  @override
  String get viewPaged => 'Pages';

  @override
  String get viewShowLabels => 'Afficher les libellés';

  @override
  String get viewShowPathBar => 'Afficher le chemin';

  @override
  String get crumbHome => 'Accueil';

  @override
  String get crumbBackHome => 'Retour à l\'accueil du catalogue';

  @override
  String get crumbJumpStart => 'Revenir au début';

  @override
  String get selectMode => 'Mode sélection';

  @override
  String get searchPageTitle => 'Rechercher dans le catalogue';

  @override
  String get searchHint => 'Saisissez votre recherche...';

  @override
  String get searchButton => 'Rechercher';

  @override
  String get searchHistory => '🕒 Historique';

  @override
  String get searchFavorites => '⭐ Favoris';

  @override
  String get searchClearHistory => 'Effacer l\'historique';

  @override
  String get searchUnsupported => 'Ce catalogue ne permet pas la recherche.';

  @override
  String get searchPin => 'Épingler aux favoris';

  @override
  String get commonRemove => 'Retirer';

  @override
  String get searchHelpTitle => 'Tableau de recherche';

  @override
  String get searchHelpSection => 'TABLEAU DE RECHERCHE';

  @override
  String get searchHelpFocus => 'Aller au champ de recherche';

  @override
  String get searchHelpSearch => 'Lancer la recherche sélectionnée';

  @override
  String get searchHelpDown => 'Passer du champ de recherche à la liste';

  @override
  String get searchHelpUp => 'Revenir de la liste au champ de recherche';

  @override
  String get searchHelpSwitch => 'Passer de l\'historique aux favoris';

  @override
  String get searchHelpDelete => 'Supprimer l\'élément sélectionné';

  @override
  String get searchHelpPin => 'Épingler aux favoris (historique uniquement)';

  @override
  String get keyDown => 'Bas';

  @override
  String get keyUp => 'Haut';

  @override
  String get keyLeftRight => 'Gauche / Droite';

  @override
  String get detailUnknownBook => 'Livre inconnu';

  @override
  String get detailReadLibraryCopy => 'Lire l\'exemplaire de la bibliothèque';

  @override
  String detailNote(String notes) {
    return 'Remarque : $notes';
  }

  @override
  String get detailStreamingUnavailable => 'Lecture en flux indisponible';

  @override
  String get detailHelpTitleLibrary => 'Commandes des détails (bibliothèque)';

  @override
  String get detailHelpTitleCatalog => 'Commandes des détails de la BD';

  @override
  String get detailHelpSection => 'COMMANDES DES DÉTAILS';

  @override
  String get detailHelpRead => 'Lire cette BD';

  @override
  String get detailHelpDownload => 'Télécharger cette BD';

  @override
  String get detailHelpScroll => 'Faire défiler les détails';

  @override
  String get detailHelpPage =>
      'Défiler d\'une page, jusqu\'en haut ou jusqu\'à la fin';

  @override
  String get detailHelpBack => 'Revenir en arrière';

  @override
  String get keyPaging => 'Page préc. / Page suiv. / Début / Fin';

  @override
  String detailFinished(int total) {
    return 'Terminé : $total pages lues';
  }

  @override
  String detailPageOfPercent(int current, int total, int percent) {
    return 'Page $current sur $total ($percent %)';
  }

  @override
  String detailPageOf(int current, int total) {
    return 'Page $current sur $total';
  }

  @override
  String detailPages(int total) {
    return '$total pages';
  }

  @override
  String detailProgress(int percent) {
    return 'Progression : $percent %';
  }

  @override
  String get detailShowLess => 'Afficher moins';

  @override
  String get detailShowMore => 'Afficher plus';

  @override
  String get detailReadNow => 'Lire';

  @override
  String get detailReadAgain => 'Relire';

  @override
  String get detailResume => 'Reprendre';

  @override
  String get detailDownload => 'Télécharger';

  @override
  String get detailBookDetails => 'Détails du livre';

  @override
  String get detailRelated => 'Voir aussi';

  @override
  String get detailPending => 'En attente...';

  @override
  String get detailDownloading => 'Téléchargement...';

  @override
  String get detailDownloaded => 'Téléchargé';

  @override
  String detailFailed(String error) {
    return 'Échec : $error';
  }

  @override
  String get detailUnknownError => 'Erreur inconnue';

  @override
  String get detailRetryDownload => 'Relancer le téléchargement';

  @override
  String get detailFilePath => 'Fichier';

  @override
  String get detailGenre => 'Genre';

  @override
  String get detailSubjects => 'Thèmes';

  @override
  String get detailLinks => 'Liens';

  @override
  String labelColon(String label) {
    return '$label :';
  }

  @override
  String get roleWriter => 'Scénariste';

  @override
  String get roleAuthor => 'Auteur';

  @override
  String get roleArtist => 'Dessinateur';

  @override
  String get rolePenciller => 'Dessinateur';

  @override
  String get roleInker => 'Encreur';

  @override
  String get roleColorist => 'Coloriste';

  @override
  String get roleLetterer => 'Lettreur';

  @override
  String get roleCoverArtist => 'Couverture';

  @override
  String get roleEditor => 'Directeur de collection';

  @override
  String get roleContributor => 'Contributeur';

  @override
  String get seeAll => 'Plus';

  @override
  String seeAllCount(int total) {
    return 'Plus ($total)';
  }

  @override
  String sizeBytes(String size) {
    return '$size o';
  }

  @override
  String sizeKB(String size) {
    return '$size Ko';
  }

  @override
  String sizeMB(String size) {
    return '$size Mo';
  }

  @override
  String sizeGB(String size) {
    return '$size Go';
  }

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '$count page',
    );
    return '$_temp0';
  }

  @override
  String openInBrowser(String url) {
    return 'Ouvrir dans le navigateur : $url';
  }

  @override
  String get commonRead => 'Lire';

  @override
  String get readerResetZoom => 'Réinitialiser le zoom en tournant la page';

  @override
  String get readerPageNumber => 'Afficher le numéro de page en tournant';

  @override
  String get readerTapTurn => 'Toucher pour tourner';

  @override
  String get readerSwipeTurn => 'Balayer pour tourner';

  @override
  String get readerTapZone => 'Largeur des zones tactiles';

  @override
  String get readerLastPage => 'Dernière page';

  @override
  String get readerFirstPage => 'Première page';

  @override
  String get readerChooseBackground => 'Choisir la couleur de fond';

  @override
  String get readerOffsetSwapped => 'Décalage des doubles pages inversé';

  @override
  String get readerOffsetReset => 'Décalage des doubles pages rétabli';

  @override
  String get commonBack => 'Retour';

  @override
  String get readerOpening => 'Ouverture…';

  @override
  String get readerSettings => 'Réglages du lecteur';

  @override
  String get readerEnterFullScreen => 'Plein écran';

  @override
  String get readerExitFullScreen => 'Quitter le plein écran';

  @override
  String get readerExit => 'Quitter le lecteur';

  @override
  String get readerShowHelp => 'Afficher l\'aide';

  @override
  String get readerPageQuality => 'Qualité des pages';

  @override
  String get readerQualityFast => 'Rapide';

  @override
  String get readerQualitySmooth => 'Lissée';

  @override
  String get readerPageScaling => 'Mise à l\'échelle';

  @override
  String get readerFitPage => 'Ajuster à la fenêtre';

  @override
  String get readerFitWidth => 'Pleine largeur';

  @override
  String get readerFitHeight => 'Pleine hauteur';

  @override
  String get readerFitOriginal => 'Taille réelle';

  @override
  String get readerFitCustom => 'Zoom personnalisé';

  @override
  String get readerDisplayMode => 'Mise en page';

  @override
  String get readerLayoutSingle => 'Page simple';

  @override
  String get readerLayoutSpread => 'Double page';

  @override
  String get readerLayoutAuto => 'Disposition automatique';

  @override
  String get readerFirstPageCover => 'La première page est la couverture';

  @override
  String get readerSwapOffset => 'Inverser le décalage des doubles pages';

  @override
  String get readerReadingFlow => 'Sens de lecture';

  @override
  String get readerLtr => 'De gauche à droite';

  @override
  String get readerRtl => 'De droite à gauche';

  @override
  String get readerContinuous => 'Défilement vertical continu';

  @override
  String get readerTurnSlide => 'Glissement';

  @override
  String get readerTurnImmediate => 'Immédiat';

  @override
  String get readerTurnDisabled => 'Désactivé';

  @override
  String get readerBackground => 'Couleur de fond';

  @override
  String get readerBgBlack => 'Noir';

  @override
  String get readerBgWhite => 'Blanc';

  @override
  String get readerBgCustom => 'Couleur personnalisée...';

  @override
  String get readerBgMedian => 'Échantillon : médiane des bords';

  @override
  String get readerBgVibrant => 'Échantillon : bords vifs';

  @override
  String get readerBgContrast => 'Échantillon : cadre contrasté des bords';

  @override
  String get readerBgSmooth => 'Échantillon : moyenne temporelle des bords';

  @override
  String get readerBgGradient => 'Échantillon : dégradé des bords sur 4 côtés';

  @override
  String get readerBgClean => 'Échantillon : marge nette des bords';

  @override
  String get readerBgVibe => 'Échantillon : ambiance unie';

  @override
  String get readerBgVibeGradient => 'Échantillon : ambiance en dégradé';

  @override
  String get readerBgTemporalVibe => 'Échantillon : ambiance temporelle';

  @override
  String get readerDeYellow => 'Contraste auto (anti-jaunissement)';

  @override
  String get readerExitTooltip => 'Quitter le lecteur';

  @override
  String readerPagePlaceholder(int page) {
    return 'Page\n$page';
  }

  @override
  String get readerHelpTitle => 'Commandes du lecteur';

  @override
  String get readerHelpNavigation => 'NAVIGATION';

  @override
  String get readerHelpPanTurn => 'Déplacer ou tourner la page (GàD/DàG)';

  @override
  String get readerHelpPanNextPrev => 'Déplacer ou page suiv. / préc.';

  @override
  String get readerHelpStepPan => 'Déplacer par pas ou page suiv. / préc.';

  @override
  String get readerHelpOverlays => 'Afficher / masquer les barres';

  @override
  String get readerHelpInfo => 'Afficher les informations du livre';

  @override
  String get readerHelpMenu => 'Afficher le menu des réglages du lecteur';

  @override
  String get readerHelpFirstLast => 'Première / dernière page';

  @override
  String get readerHelpPrevNextBook =>
      'Livre précédent / suivant (selon le sens de lecture)';

  @override
  String get readerHelpSwipe =>
      'Tourner la page (glisser à 2 doigts ou à la souris)';

  @override
  String get readerHelpFullscreen => 'Basculer en plein écran';

  @override
  String get readerHelpZoomPan => 'ZOOM ET DÉPLACEMENT';

  @override
  String get readerHelpDynamicZoom => 'Zoom dynamique';

  @override
  String get readerHelpPinch => 'Zoom dynamique au pavé tactile';

  @override
  String get readerHelpStepZoom => 'Zoom par pas';

  @override
  String get readerHelpResetZoom => 'Réinitialiser le zoom (ajuster à la page)';

  @override
  String get readerHelpCycleZoom => 'Parcourir les niveaux de zoom';

  @override
  String get readerHelpDragPan => 'Déplacer une fois zoomé (souris / 2 doigts)';

  @override
  String get readerHelpFlowLayout => 'SENS ET DISPOSITION';

  @override
  String get readerHelpCycleFlow =>
      'Changer de sens de lecture (GàD > DàG > continu)';

  @override
  String get readerHelpCycleDisplay =>
      'Changer de mode d\'affichage (simple > double > auto)';

  @override
  String get readerHelpSwapOffset => 'Inverser le décalage des doubles pages';

  @override
  String get readerHelpCycleFit =>
      'Changer d\'ajustement (fenêtre > largeur > hauteur > 1:1)';

  @override
  String get readerHelpSmartScroll => 'DÉFILEMENT INTELLIGENT';

  @override
  String get readerHelpFlowPan =>
      'Déplacer dans le sens de lecture, puis tourner la page';

  @override
  String get readerHelpOppositePan =>
      'Déplacer dans le sens inverse, puis tourner la page';

  @override
  String get readerHelpBumper =>
      'Au bord de la page, un second appui est nécessaire';

  @override
  String get keyLeftRightArrows => 'Gauche / Droite';

  @override
  String get keyUpDown => 'Haut / Bas';

  @override
  String get keyEnterReturn => 'Entrée';

  @override
  String get keySwipeDrag => 'Balayer / glisser';

  @override
  String get keyCtrlWheel => 'Ctrl + molette';

  @override
  String get keyPinch => 'Pincer';

  @override
  String get keyDoubleClick => 'Double-clic';

  @override
  String get keyDrag => 'Glisser';

  @override
  String get keySpaceWheelDown => 'Espace / molette vers le bas';

  @override
  String get keyShiftSpaceUp => 'Maj+Espace / Haut';

  @override
  String get keyPageEdge => 'Bord de la page';

  @override
  String get readerNextComic => 'BD suivante';

  @override
  String get readerPreviousComic => 'BD précédente';

  @override
  String get readerNoCover => 'Pas de couverture';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsThemeMode => 'Thème';

  @override
  String get settingsUiScale => 'Taille de l\'interface';

  @override
  String get settingsSmaller => 'Plus petit (Ctrl + -)';

  @override
  String get settingsLarger => 'Plus grand (Ctrl + +)';

  @override
  String get settingsInterfaceMode => 'Interface';

  @override
  String get keepModeTitle => 'Garder cette interface ?';

  @override
  String keepModeMessage(int seconds) {
    return 'Retour à TV dans $seconds s.';
  }

  @override
  String get keepModeSwitchBack => 'Revenir';

  @override
  String get keepModeKeep => 'Garder';

  @override
  String settingsModeAutomatic(String mode) {
    return 'Automatique ($mode)';
  }

  @override
  String get modeDesktop => 'Ordinateur';

  @override
  String get modeTouch => 'Tactile';

  @override
  String get modeTv => 'TV';

  @override
  String get settingsUiSounds => 'Sons de l\'interface';

  @override
  String get soundOff => 'Désactivés';

  @override
  String get soundImperceptible => 'Imperceptibles';

  @override
  String get soundQuiet => 'Discrets';

  @override
  String get soundNormal => 'Normaux';

  @override
  String get settingsLibraryFolder => 'Dossier de la bibliothèque';

  @override
  String get settingsAllowNonComics =>
      'Autoriser le téléchargement de formats autres que BD (p. ex. EPUB/MOBI)';

  @override
  String get settingsDebug => 'Débogage';

  @override
  String get settingsAdvanced => 'Avancé';

  @override
  String get settingsAlwaysCollapseMenu =>
      'Afficher « Toujours replier » dans les menus des groupes des catalogues';

  @override
  String get settingsDebugZoom => 'Afficher le niveau de zoom dans le lecteur';

  @override
  String get settingsDebugBar =>
      'Afficher la barre de débogage dans les catalogues';

  @override
  String get settingsDebugLog => 'Voir le journal récent';

  @override
  String get settingsInputDiagnostics => 'Diagnostic des entrées…';

  @override
  String get settingsMaintenance => 'Maintenance';

  @override
  String get settingsMaintenanceHint =>
      'Opérations de maintenance pour libérer de l\'espace ou corriger la base de données :';

  @override
  String get settingsClearImageCache => 'Vider le cache des images';

  @override
  String get settingsImageCacheCleared => 'Cache des images vidé !';

  @override
  String get settingsClearDataCache => 'Vider le cache des données';

  @override
  String get settingsDataCacheCleared => 'Cache des données vidé !';

  @override
  String get settingsWipeLibrary => 'Effacer la base de la bibliothèque';

  @override
  String get settingsWipeLibraryMessage =>
      'Voulez-vous vraiment réinitialiser la base de données de la bibliothèque locale ?\n\nATTENTION : toute la progression de lecture des BD locales sera définitivement effacée. La base sera reconstruite automatiquement à votre prochaine visite de la bibliothèque.';

  @override
  String get settingsWipe => 'Effacer';

  @override
  String get settingsLibraryWiped =>
      'La base de données de la bibliothèque locale a été effacée.';

  @override
  String get settingsAbout => 'À propos';

  @override
  String get settingsAppDescription =>
      'Un navigateur, lecteur en flux, gestionnaire de téléchargements et lecteur de BD pour catalogues OPDS';

  @override
  String get settingsProjectHome => 'Page du projet sur GitHub';

  @override
  String get settingsLicenses => 'Licences open source';

  @override
  String get themeLight => 'Classique clair';

  @override
  String get themeDark => 'Classique sombre';

  @override
  String get themeOled => 'Noir';

  @override
  String get themeBlue => 'Bleu sombre';

  @override
  String get themeLightBlue => 'Bleu clair';

  @override
  String get folderChange => 'Changer de dossier...';

  @override
  String get folderWhere => 'Où est-il ?';

  @override
  String get folderFilesBefore =>
      'La bibliothèque se trouve dans l\'app Fichiers, sous';

  @override
  String get folderFilesLocation => 'Sur mon iPad (ou iPhone) › ComicCatcher';

  @override
  String get folderFilesAfter =>
      'Les BD que vous téléchargez y sont enregistrées, et vous pouvez aussi y copier les vôtres avec l\'app Fichiers.';

  @override
  String get commonOk => 'OK';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String folderUpdated(String name) {
    return 'Dossier de la bibliothèque : $name';
  }

  @override
  String get folderChoose => 'Choisir un dossier...';

  @override
  String get folderChooseHint =>
      'La bibliothèque est dans le stockage privé de l\'app, inaccessible aux autres apps. Choisissez un dossier où lire vos BD ; les téléchargements y iront aussi.';

  @override
  String get storageTitle => 'BD dans le stockage de l\'app';

  @override
  String storageComics(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count BD',
      one: '$count BD',
    );
    return '$_temp0 ($size)';
  }

  @override
  String storageMessage(int count, String comics, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$comics se trouvent dans le stockage privé de l\'app, inaccessible aux autres apps et effacé à la désinstallation de l\'app.\n\nLes déplacer vers $folder ?',
      one:
          '$comics se trouve dans le stockage privé de l\'app, inaccessible aux autres apps et effacé à la désinstallation de l\'app.\n\nLa déplacer vers $folder ?',
    );
    return '$_temp0';
  }

  @override
  String get storageMove => 'Déplacer';

  @override
  String get storageLeave => 'Laisser';

  @override
  String storageMoving(int done, int total) {
    return 'Déplacement $done sur $total...';
  }

  @override
  String get storageDeleting => 'Suppression...';

  @override
  String storageMoved(String comics, String folder) {
    return '$comics déplacée(s) vers $folder';
  }

  @override
  String storageDeleted(String comics) {
    return '$comics supprimée(s)';
  }

  @override
  String storageStopped(int done, int total, String error) {
    return 'Arrêt après $done sur $total : $error';
  }

  @override
  String storageLeft(int count, String size) {
    return 'BD restées dans le stockage de l\'app : $count ($size)';
  }

  @override
  String get storageMoveOrDelete => 'Déplacer ou supprimer...';

  @override
  String get colorSelect => 'Choisir une couleur';

  @override
  String get colorHex => 'Hex';

  @override
  String get downloadsTitle => 'Téléchargements';

  @override
  String get downloadsClearCompleted => 'Effacer les terminés';

  @override
  String get downloadsNone => 'Aucun téléchargement en cours';

  @override
  String get downloadsCancel => 'Annuler le téléchargement';

  @override
  String get downloadsRemove => 'Retirer de la liste';

  @override
  String get tvSetupTitle => 'Configurer depuis un autre appareil';

  @override
  String get tvSetupHowTo =>
      'Sur un téléphone ou un ordinateur du même réseau, scannez le code ou ouvrez :';

  @override
  String get tvSetupNoNetwork => 'Cet appareil n\'est connecté à aucun réseau.';

  @override
  String get tvSetupStarting => 'Démarrage…';

  @override
  String get tvSetupAccept => 'Accepter';

  @override
  String get tvSetupReject => 'Refuser';

  @override
  String tvSetupAdd(String name, String url) {
    return 'Ajouter le catalogue « $name » ($url) ?';
  }

  @override
  String tvSetupSave(String name) {
    return 'Enregistrer les modifications de « $name » ?';
  }

  @override
  String tvSetupSaveRenamed(String name, String newName) {
    return 'Enregistrer les modifications de « $name » (renommé « $newName ») ?';
  }

  @override
  String tvSetupDelete(String name) {
    return 'Supprimer le catalogue « $name » ?';
  }

  @override
  String get connectionSuccess => 'RÉUSSITE';

  @override
  String get connectionFailed => 'ÉCHEC DE LA CONNEXION';

  @override
  String get headerMore => 'Plus';

  @override
  String get helpDefaultTitle => 'Commandes';

  @override
  String get helpGlobalNavigation => 'NAVIGATION GÉNÉRALE';

  @override
  String get helpJumpCatalogs => 'Aller à la liste des catalogues';

  @override
  String get helpJumpLibrary => 'Aller à la bibliothèque';

  @override
  String get helpAdjustScale => 'Ajuster la taille de l\'interface';

  @override
  String get helpResetScale => 'Réinitialiser la taille de l\'interface';

  @override
  String get helpFullscreen => 'Basculer en plein écran';

  @override
  String get helpRefresh => 'Actualiser la vue';

  @override
  String get helpQuit => 'Quitter l\'application';

  @override
  String get helpHelp => 'AIDE';

  @override
  String get helpToggle => 'Afficher / masquer cette aide';

  @override
  String get helpClose =>
      'Cliquez n\'importe où ou appuyez sur une touche pour fermer';

  @override
  String get helpKeyboardCursor => 'CURSEUR CLAVIER';

  @override
  String get helpCursorMove =>
      'Activer le curseur et parcourir les cartes visibles';

  @override
  String get helpCursorOpen => 'Ouvrir la carte sélectionnée';

  @override
  String get helpCursorMenu => 'Ouvrir le menu de la carte sélectionnée';

  @override
  String get helpCursorSelect => 'Sélectionner / désélectionner la carte';

  @override
  String get helpCursorExit => 'Quitter le mode curseur';

  @override
  String get helpViewControls => 'COMMANDES D\'AFFICHAGE';

  @override
  String get helpToggleLabels => 'Afficher / masquer les libellés';

  @override
  String get helpCardSize => 'Cartes plus grandes / plus petites';

  @override
  String get helpSelectMode => 'Activer / désactiver le mode sélection';

  @override
  String get helpToggleSections => 'Déplier / replier toutes les sections';

  @override
  String get helpToggleSection => 'Déplier / replier la section active';

  @override
  String get helpFollowLink =>
      'Suivre le lien de la section (p. ex. Tout voir)';

  @override
  String get keyCtrlArrows => 'Ctrl + flèches';

  @override
  String get keyMenu => 'Menu / Maj+F10';

  @override
  String get keySpace => 'Espace';

  @override
  String get keyEscMouseOther => 'Échap / souris / autre touche';

  @override
  String get cardLoading => 'Chargement';

  @override
  String get connectionGotIt => 'Compris';

  @override
  String downloadStarted(String title) {
    return 'Téléchargement de « $title » lancé';
  }

  @override
  String get libraryMiscGroup => 'Divers';

  @override
  String libraryMiscGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Divers',
    );
    return '$_temp0';
  }

  @override
  String setupPageApp(String device) {
    return 'ComicCatcher sur $device';
  }

  @override
  String get setupPageCatalogs => 'Catalogues';

  @override
  String get setupPageNone => 'Aucun pour l\'instant.';

  @override
  String get setupPageAdd => 'Ajouter un catalogue';

  @override
  String setupPageAsksChange(String app) {
    return '$app demande confirmation avant toute modification.';
  }

  @override
  String setupPageEditTitle(String name) {
    return 'Modifier $name';
  }

  @override
  String get setupPageName => 'Nom';

  @override
  String get setupPageAddress => 'Adresse (URL)';

  @override
  String get setupPageMethod => 'Méthode';

  @override
  String get setupPageAuthNone => 'Aucune';

  @override
  String get setupPageAuthBasic => 'Nom d\'utilisateur et mot de passe';

  @override
  String get setupPageAuthToken => 'Jeton';

  @override
  String get setupPageAuthApiKey => 'Clé d\'API';

  @override
  String get setupPageUsername => 'Nom d\'utilisateur';

  @override
  String get setupPagePassword => 'Mot de passe';

  @override
  String get setupPageUnchanged => '(inchangé)';

  @override
  String get setupPageVerify => 'Vérifier le certificat du serveur';

  @override
  String get setupPageSkip => 'Passer l\'écran de détails du livre';

  @override
  String get setupPagePaging => 'Pagination';

  @override
  String get setupPageScrolled => 'Défilement';

  @override
  String get setupPagePaged => 'Pages';

  @override
  String get setupPageHeaders =>
      'En-têtes personnalisés (un « Nom: valeur » par ligne)';

  @override
  String get setupPageSend => 'Envoyer à ComicCatcher';

  @override
  String setupPageAsksSave(String app) {
    return '$app demande confirmation avant d\'enregistrer.';
  }

  @override
  String get setupPageBack => 'Retour à la liste';

  @override
  String get setupPageDone => 'Terminé';

  @override
  String get setupPageNotDone => 'Non effectué';

  @override
  String get setupPageNeedsNameUrl =>
      'Un catalogue doit avoir un nom et une adresse.';

  @override
  String setupPageDeclined(String app) {
    return 'Non enregistré : la modification a été refusée sur $app.';
  }

  @override
  String setupPageSaved(String name) {
    return 'Enregistré : « $name ».';
  }

  @override
  String setupPageDeleted(String name) {
    return 'Supprimé : « $name ».';
  }

  @override
  String get feedFallbackPage => 'Catalogue';

  @override
  String get feedFallbackBrowse => 'Parcourir';

  @override
  String get feedFallbackPublications => 'Publications';

  @override
  String get feedFallbackGroup => 'Groupe';

  @override
  String get feedFallbackUp => 'Haut';

  @override
  String get feedFallbackUntitled => 'Sans titre';

  @override
  String get feedFallbackUnknown => 'Inconnu';

  @override
  String get libraryNoSeries => 'Sans série';

  @override
  String get libraryUnknownPublisher => 'Éditeur inconnu';

  @override
  String get libraryUnknownWriter => 'Scénariste inconnu';

  @override
  String get libraryUnknownArtist => 'Dessinateur inconnu';

  @override
  String get libraryUnknownComic => 'BD inconnue';

  @override
  String get libraryScanStarting => 'Début de l\'analyse...';

  @override
  String get libraryScanDiscovering => 'Recherche des fichiers...';

  @override
  String libraryScanUpdated(int current, int total) {
    return '$current/$total mis à jour...';
  }

  @override
  String settingsBuild(String commit) {
    return 'Version $commit';
  }

  @override
  String get settingsDevelopmentBuild => 'Version de développement';

  @override
  String connectionConnected(String url, int status) {
    return 'Connexion réussie à $url.\nCode d\'état : $status';
  }

  @override
  String connectionStatus(int status) {
    return 'Le serveur a répondu avec le code $status';
  }

  @override
  String connectionError(String detail) {
    return 'Erreur : $detail';
  }

  @override
  String get connectionCloudflare =>
      'Ce serveur est protégé par une vérification de navigateur Cloudflare que les applications OPDS ne peuvent pas passer.';

  @override
  String get storageAppPrivate => 'Stockage de l\'app (privé)';

  @override
  String get storageAppInFiles => 'Stockage de l\'app (dans Fichiers)';

  @override
  String get libraryViewGrid => 'Toutes les BD';

  @override
  String get libraryViewBySeries => 'Regroupé par série';

  @override
  String get libraryViewByPublisher => 'Regroupé par éditeur';

  @override
  String get libraryViewByWriter => 'Regroupé par scénariste';

  @override
  String get libraryViewByArtist => 'Regroupé par dessinateur';

  @override
  String get libraryViewFiles => 'Fichiers';

  @override
  String get readerSectionReading => 'Lecture';

  @override
  String get readerSectionAppearance => 'Apparence';

  @override
  String get readerSectionPageTurning => 'Tourner les pages';

  @override
  String get viewSectionGeneral => 'Général';

  @override
  String get viewSectionCards => 'Cartes';

  @override
  String get viewSectionCatalog => 'Ce catalogue';

  @override
  String get librarySectionView => 'Affichage';

  @override
  String get librarySectionSort => 'Tri';

  @override
  String get settingsSectionAppearance => 'Apparence';

  @override
  String get settingsSectionLibrary => 'Bibliothèque';

  @override
  String get settingsStartupAnimation => 'Animation au démarrage';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsLanguageAutomatic => 'Automatique';

  @override
  String get settingsSectionOther => 'Autres';

  @override
  String get settingsStorage => 'Stockage';

  @override
  String storageUsedByApp(String size) {
    return 'Utilisé par l\'app : $size';
  }

  @override
  String storageCovers(String size) {
    return 'Miniatures $size';
  }

  @override
  String storageDatabase(String size) {
    return 'Base de données $size';
  }

  @override
  String storageOther(String size) {
    return 'Journal et icônes $size';
  }

  @override
  String storageLibrary(String size) {
    return 'Bandes dessinées $size';
  }

  @override
  String storageRecentlyDeleted(String size) {
    return 'Supprimés récemment (dans Fichiers) $size';
  }

  @override
  String storageFreeOf(String free, String total) {
    return '$free libres sur $total';
  }

  @override
  String themeServerDark(String server) {
    return '$server sombre';
  }

  @override
  String themeServerLight(String server) {
    return '$server clair';
  }

  @override
  String libraryFolderUsage(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fichiers',
      one: '1 fichier',
    );
    return '$_temp0 · $size';
  }

  @override
  String get readerClip => 'Découper et partager';

  @override
  String get readerClipHint => 'Faites glisser pour tracer un cadre';

  @override
  String get readerClipConfirm => 'Découper';

  @override
  String readerClipSize(int width, int height) {
    return '$width × $height pixels';
  }

  @override
  String get readerClipShare => 'Partager';

  @override
  String get readerClipCopy => 'Copier';

  @override
  String get readerClipSave => 'Enregistrer sous…';

  @override
  String get readerClipCopied => 'Copiée dans le presse-papiers';

  @override
  String get readerClipCopyFailed => 'Impossible de copier l\'image';

  @override
  String readerClipSaved(String path) {
    return 'Enregistrée dans $path';
  }

  @override
  String get settingsStartScreen => 'Écran de démarrage';

  @override
  String get settingsStartLastVisited => 'Dernière visitée';

  @override
  String get settingsStartCatalogList => 'Liste des catalogues';

  @override
  String get settingsSectionStartup => 'Démarrage';

  @override
  String get catalogsImportOffer =>
      'Importer les catalogues de ComicCatcher 0.7';

  @override
  String get catalogsImportTitle => 'Importer depuis ComicCatcher 0.7';

  @override
  String catalogsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catalogues',
      one: '1 catalogue',
    );
    return '$_temp0, avec leurs identifiants et recherches.';
  }

  @override
  String get catalogsImportLibrary => 'Utiliser son dossier de bibliothèque ?';

  @override
  String get catalogsImportAction => 'Importer';

  @override
  String get uploadPageTitle => 'Ajouter des bandes dessinées';

  @override
  String get uploadPageChoose => 'Fichiers de BD (CBZ, CBR, CB7, CBT ou PDF)';

  @override
  String get uploadPageSend => 'Envoyer';

  @override
  String get uploadPageWaiting => 'En attente…';

  @override
  String uploadPageAdded(String name) {
    return 'Ajouté à la bibliothèque sous le nom $name';
  }

  @override
  String uploadPageNotComic(String name) {
    return '$name n\'est pas un fichier de BD (CBZ, CBR, CB7, CBT ou PDF).';
  }

  @override
  String get uploadPageFailed => 'Envoi impossible.';

  @override
  String uploadPageNote(String app) {
    return 'Les fichiers vont directement dans la bibliothèque de $app, tant que son écran pour cela est ouvert.';
  }

  @override
  String get tvUploadTitle => 'Ajouter des BD depuis un autre appareil';

  @override
  String get tvUploadAbout =>
      'Les fichiers de BD envoyés depuis cette page sont ajoutés à la bibliothèque tant que cet écran est ouvert.';

  @override
  String get tvUploadAdded => 'Ajoutés';

  @override
  String get tvPageHttps => 'Utiliser une connexion chiffrée';

  @override
  String get tvPageUnencrypted =>
      'Aucun chiffrement. Les données envoyées depuis cette page traversent votre réseau domestique sans chiffrement.';

  @override
  String get tvPageEncrypted =>
      'Chiffrement activé. La première fois qu\'un navigateur ouvre cette page, il affiche un avertissement au sujet de cet appareil. Choisissez de continuer (souvent sous Paramètres avancés).';

  @override
  String popoverAppliesToSelected(int count) {
    return 'S\'applique aux $count sélectionnés';
  }

  @override
  String get catalogKindOpds2 => 'Catalogue OPDS 2.0';

  @override
  String get catalogKindOpds12 => 'Catalogue OPDS 1.2';

  @override
  String get catalogNeedsOpds2 => 'Nécessite un catalogue OPDS 2.0';

  @override
  String get viewLayout => 'Disposition';

  @override
  String get viewLayoutCards => 'Cartes';

  @override
  String get viewLayoutMixed => 'Mixte';

  @override
  String get viewLayoutLists => 'Listes';

  @override
  String get viewLayoutMixedDetail =>
      'Listes pour la navigation, cartes pour les livres';
}
