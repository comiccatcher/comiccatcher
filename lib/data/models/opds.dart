// Named constants for JSON/XML mapping keys and values
const String kKeyHref = 'href';
const String kKeyType = 'type';
const String kKeyRel = 'rel';
const String kKeyTitle = 'title';
const String kKeyTemplated = 'templated';
const String kKeyProperties = 'properties';
const String kKeySize = 'size';
const String kKeyName = 'name';
const String kKeySortAs = 'sortAs';
const String kKeyRole = 'role';
const String kKeyLinks = 'links';
const String kKeyIdentifier = 'identifier';
const String kKeyPosition = 'position';
const String kKeyNumberOfItems = 'numberOfItems';
const String kKeySeries = 'series';
const String kKeyCollection = 'collection';
const String kKeyLayout = 'layout';
const String kKeyOrientation = 'orientation';
const String kKeySpread = 'spread';
const String kKeyClipped = 'clipped';
const String kKeyFit = 'fit';
const String kKeySubtitle = 'subtitle';
const String kKeyAuthor = 'author';
const String kKeyTranslator = 'translator';
const String kKeyEditor = 'editor';
const String kKeyArtist = 'artist';
const String kKeyCoverArtist = 'coverArtist';
const String kKeyCoverArtistSnake = 'cover_artist';
const String kKeyIllustrator = 'illustrator';
const String kKeyLetterer = 'letterer';
const String kKeyPenciler = 'penciler';
const String kKeyPenciller = 'penciller';
const String kKeyColorist = 'colorist';
const String kKeyInker = 'inker';
const String kKeyContributor = 'contributor';
const String kKeyPublisher = 'publisher';
const String kKeyImprint = 'imprint';
const String kKeyDescription = 'description';
const String kKeyPublished = 'published';
const String kKeySubject = 'subject';
const String kKeyLanguage = 'language';
const String kKeyModified = 'modified';
const String kKeyConformsTo = 'conformsTo';
const String kKeyNumberOfBytes = 'numberOfBytes';
const String kKeyBelongsTo = 'belongsTo';
const String kKeyPresentation = 'presentation';
const String kKeyItemsPerPage = 'itemsPerPage';
const String kKeyCurrentPage = 'currentPage';
const String kKeyNumberOfPages = 'numberOfPages';
const String kKeyId = 'id';
const String kKeyImages = 'images';
const String kKeyReadingOrder = 'readingOrder';
const String kKeyResources = 'resources';
const String kKeyActions = 'actions';
const String kKeyPublications = 'publications';
const String kKeyNavigation = 'navigation';
const String kKeyGroups = 'groups';
const String kKeyFacets = 'facets';
const String kKeyAuthentication = 'authentication';
const String kKeyMetadata = 'metadata';
const String kKeyActive = 'active';
const String kKeyCount = 'count';
const String kKeyLabel = 'label';
const String kKeyTerm = 'term';
const String kKeyFacetGroup = 'facetGroup';
const String kKeyActiveFacet = 'activeFacet';

// Rel names and types constants
const String kRelSelf = 'self';
const String kRelAlternate = 'alternate';
const String kRelNext = 'next';
const String kRelPrevious = 'previous';
const String kRelFirst = 'first';
const String kRelLast = 'last';
const String kRelSearch = 'search';
const String kRelFacet = 'facet';
const String kRelSubsection = 'subsection';
const String kRelStart = 'start';
const String kRelThumbnail = 'thumbnail';
const String kRelImage = 'image';

const String kTypeOpenSearch = 'application/opensearchdescription+xml';
const String kTypeAtomXml = 'application/atom+xml';
const String kTypeOpdsJson = 'application/opds+json';

const String kRoleCoverArtist = 'coverartist';

class Link {
  final String? href;
  final String? type;
  final dynamic rel; // Can be String or List<String>
  final String? title;
  final bool templated;
  final Map<String, dynamic>? properties;
  final int? size;

  Link({
    this.href,
    this.type,
    this.rel,
    this.title,
    this.templated = false,
    this.properties,
    this.size,
  });

  bool hasRel(String relation) {
    if (rel == null) return false;
    if (rel is String) return rel == relation;
    if (rel is List) return (rel as List).contains(relation);
    return false;
  }

  factory Link.fromJson(Map<String, dynamic> json) {
    return Link(
      href: json[kKeyHref] as String?,
      type: json[kKeyType] as String?,
      rel: json[kKeyRel],
      title: json[kKeyTitle] as String?,
      templated: json[kKeyTemplated] as bool? ?? false,
      properties: json[kKeyProperties] as Map<String, dynamic>?,
      size: json[kKeySize] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (href != null) kKeyHref: href,
      if (type != null) kKeyType: type,
      if (rel != null) kKeyRel: rel,
      if (title != null) kKeyTitle: title,
      kKeyTemplated: templated,
      if (properties != null) kKeyProperties: properties,
      if (size != null) kKeySize: size,
    };
  }
}

class Contributor {
  final String name;
  final String? sortAs;
  final String? role;
  final List<Link>? links;

  Contributor({
    required this.name,
    this.sortAs,
    this.role,
    this.links,
  });

  factory Contributor.fromJson(dynamic json) {
    if (json is String) {
      return Contributor(name: json);
    }
    if (json is Map<String, dynamic>) {
      String? parsedName = json[kKeyName] as String?;
      if (parsedName == null || parsedName.isEmpty) {
        parsedName = (json[kKeyTitle] ?? json[kKeyLabel] ?? json).toString();
      }
      final linksJson = json[kKeyLinks];
      List<Link>? parsedLinks;
      if (linksJson is List) {
        parsedLinks = linksJson.map((l) => Link.fromJson(l as Map<String, dynamic>)).toList();
      }
      return Contributor(
        name: parsedName,
        sortAs: json[kKeySortAs] as String?,
        role: json[kKeyRole] as String?,
        links: parsedLinks,
      );
    }
    return Contributor(name: json.toString());
  }
}

class Collection {
  final String name;
  final String? sortAs;
  final String? identifier;
  final dynamic position; // String or double
  final int? numberOfItems;
  final List<Link>? links;

  Collection({
    required this.name,
    this.sortAs,
    this.identifier,
    this.position,
    this.numberOfItems,
    this.links,
  });

  factory Collection.fromJson(dynamic json) {
    if (json is String) {
      return Collection(name: json);
    }
    if (json is Map<String, dynamic>) {
      final linksJson = json[kKeyLinks];
      List<Link>? parsedLinks;
      if (linksJson is List) {
        parsedLinks = linksJson.map((l) => Link.fromJson(l as Map<String, dynamic>)).toList();
      }
      return Collection(
        name: (json[kKeyName] ?? '').toString(),
        sortAs: json[kKeySortAs] as String?,
        identifier: json[kKeyIdentifier] as String?,
        position: json[kKeyPosition],
        numberOfItems: json[kKeyNumberOfItems] as int?,
        links: parsedLinks,
      );
    }
    return Collection(name: json.toString());
  }
}

class BelongsTo {
  final List<Collection>? series;
  final List<Collection>? collection;

  BelongsTo({
    this.series,
    this.collection,
  });

  factory BelongsTo.fromJson(dynamic json) {
    if (json is String) {
      return BelongsTo(series: [Collection(name: json)]);
    }
    if (json is Map<String, dynamic>) {
      List<Collection>? parsedSeries;
      List<Collection>? parsedCollection;

      if (json.containsKey(kKeySeries)) {
        final val = json[kKeySeries];
        if (val is List) {
          parsedSeries = val.map((item) => Collection.fromJson(item)).toList();
        } else if (val != null) {
          parsedSeries = [Collection.fromJson(val)];
        }
      }
      if (json.containsKey(kKeyCollection)) {
        final val = json[kKeyCollection];
        if (val is List) {
          parsedCollection = val.map((item) => Collection.fromJson(item)).toList();
        } else if (val != null) {
          parsedCollection = [Collection.fromJson(val)];
        }
      }
      return BelongsTo(series: parsedSeries, collection: parsedCollection);
    }
    return BelongsTo();
  }
}

class Presentation {
  final String? layout; // fixed, reflowable
  final String? orientation; // landscape, portrait, auto
  final String? spread; // auto, landscape, both, none
  final bool? clipped;
  final String? fit; // contain, cover, width, height

  Presentation({
    this.layout,
    this.orientation,
    this.spread,
    this.clipped,
    this.fit,
  });

  factory Presentation.fromJson(Map<String, dynamic> json) {
    return Presentation(
      layout: json[kKeyLayout] as String?,
      orientation: json[kKeyOrientation] as String?,
      spread: json[kKeySpread] as String?,
      clipped: json[kKeyClipped] as bool?,
      fit: json[kKeyFit] as String?,
    );
  }
}

class Metadata {
  final String? title;
  final String? subtitle;
  final String? identifier;
  List<Contributor>? authors;
  final List<Contributor>? translators;
  final List<Contributor>? editors;
  List<Contributor>? artists;
  List<Contributor>? coverArtists;
  final List<Contributor>? illustrators;
  final List<Contributor>? letterers;
  final List<Contributor>? pencilers;
  final List<Contributor>? colorists;
  final List<Contributor>? inkers;
  final List<Contributor>? contributors;
  final List<Contributor>? publishers;
  final List<Contributor>? imprints;
  final String? description;
  final String? published;
  final dynamic subject; // String or List
  final dynamic language; // String or List<String>
  final String? modified;
  final dynamic conformsTo; // String or List<String>
  final int? numberOfBytes;
  final BelongsTo? belongsTo;
  final Presentation? presentation;
  int? numberOfItems;
  int? itemsPerPage;
  int? currentPage;
  int? numberOfPages;

  Metadata({
    this.title,
    this.subtitle,
    this.identifier,
    this.authors,
    this.translators,
    this.editors,
    this.artists,
    this.coverArtists,
    this.illustrators,
    this.letterers,
    this.pencilers,
    this.colorists,
    this.inkers,
    this.contributors,
    this.publishers,
    this.imprints,
    this.description,
    this.published,
    this.subject,
    this.language,
    this.modified,
    this.conformsTo,
    this.numberOfBytes,
    this.belongsTo,
    this.presentation,
    this.numberOfItems,
    this.itemsPerPage,
    this.currentPage,
    this.numberOfPages,
  });

  factory Metadata.fromJson(Map<String, dynamic> json) {
    List<Contributor>? parseContributorsHelper(dynamic value) {
      if (value == null) return null;
      if (value is List) {
        return value.map((item) => Contributor.fromJson(item)).toList();
      }
      return [Contributor.fromJson(value)];
    }

    final meta = Metadata(
      title: json[kKeyTitle] as String?,
      subtitle: json[kKeySubtitle] as String?,
      identifier: json[kKeyIdentifier] as String?,
      authors: parseContributorsHelper(json[kKeyAuthor]),
      translators: parseContributorsHelper(json[kKeyTranslator]),
      editors: parseContributorsHelper(json[kKeyEditor]),
      artists: parseContributorsHelper(json[kKeyArtist]),
      coverArtists: parseContributorsHelper(json[kKeyCoverArtist] ?? json[kKeyCoverArtistSnake]),
      illustrators: parseContributorsHelper(json[kKeyIllustrator]),
      letterers: parseContributorsHelper(json[kKeyLetterer]),
      pencilers: parseContributorsHelper(json[kKeyPenciler] ?? json[kKeyPenciller]),
      colorists: parseContributorsHelper(json[kKeyColorist]),
      inkers: parseContributorsHelper(json[kKeyInker]),
      contributors: parseContributorsHelper(json[kKeyContributor]),
      publishers: parseContributorsHelper(json[kKeyPublisher]),
      imprints: parseContributorsHelper(json[kKeyImprint]),
      description: json[kKeyDescription] as String?,
      published: json[kKeyPublished]?.toString(),
      subject: json[kKeySubject],
      language: json[kKeyLanguage],
      modified: json[kKeyModified] as String?,
      conformsTo: json[kKeyConformsTo],
      numberOfBytes: json[kKeyNumberOfBytes] as int?,
      belongsTo: json[kKeyBelongsTo] != null ? BelongsTo.fromJson(json[kKeyBelongsTo]) : null,
      presentation: json[kKeyPresentation] != null ? Presentation.fromJson(json[kKeyPresentation] as Map<String, dynamic>) : null,
      numberOfItems: json[kKeyNumberOfItems] as int?,
      itemsPerPage: json[kKeyItemsPerPage] as int?,
      currentPage: json[kKeyCurrentPage] as int?,
      numberOfPages: json[kKeyNumberOfPages] as int?,
    );

    // Conflate cover artists: Move artists with role 'coverartist' to coverArtist list.
    if (meta.artists != null) {
      final nonCover = <Contributor>[];
      final moved = <Contributor>[];
      for (final c in meta.artists!) {
        if (c.role?.toLowerCase() == kRoleCoverArtist) {
          moved.add(c);
        } else {
          nonCover.add(c);
        }
      }
      if (moved.isNotEmpty) {
        meta.artists = nonCover.isNotEmpty ? nonCover : null;
        meta.coverArtists ??= <Contributor>[];
        meta.coverArtists!.addAll(moved);
      }
    }

    return meta;
  }
}

class Publication {
  final String? id;
  final Metadata? metadata;
  final List<Link>? links;
  final List<Link>? images;
  final List<Link>? readingOrder;
  final List<Link>? resources;
  final List<Link>? actions;
  final BelongsTo? belongsTo;

  Publication({
    this.id,
    this.metadata,
    this.links,
    this.images,
    this.readingOrder,
    this.resources,
    this.actions,
    this.belongsTo,
  });

  bool get isDivina {
    if (metadata != null && metadata!.conformsTo != null) {
      final conforms = metadata!.conformsTo;
      if (conforms is String && conforms.contains('divina')) return true;
      if (conforms is List && conforms.any((c) => c.toString().contains('divina'))) return true;
    }
    if (readingOrder != null && readingOrder!.isNotEmpty) {
      final firstType = readingOrder!.first.type;
      if (firstType != null && firstType.toLowerCase().contains('image/')) {
        return true;
      }
    }
    return false;
  }

  String get identifier {
    if (id != null && id!.isNotEmpty) return id!;
    if (metadata != null && metadata!.identifier != null) return metadata!.identifier!;
    return '';
  }

  factory Publication.fromJson(Map<String, dynamic> json) {
    List<Link>? parseLinksHelper(dynamic list) {
      if (list is List) {
        return list.map((l) => Link.fromJson(l as Map<String, dynamic>)).toList();
      }
      return null;
    }

    final parsedMetadata = json[kKeyMetadata] != null ? Metadata.fromJson(json[kKeyMetadata] as Map<String, dynamic>) : null;
    return Publication(
      id: (json[kKeyId] ?? parsedMetadata?.identifier)?.toString(),
      metadata: parsedMetadata,
      links: parseLinksHelper(json[kKeyLinks]),
      images: parseLinksHelper(json[kKeyImages]),
      readingOrder: parseLinksHelper(json[kKeyReadingOrder]),
      resources: parseLinksHelper(json[kKeyResources]),
      actions: parseLinksHelper(json[kKeyActions]),
      belongsTo: json[kKeyBelongsTo] != null ? BelongsTo.fromJson(json[kKeyBelongsTo]) : null,
    );
  }
}

class Group {
  final Metadata metadata;
  final List<Link>? links;
  final List<Publication>? publications;
  final List<Link>? navigation;

  Group({
    required this.metadata,
    this.links,
    this.publications,
    this.navigation,
  });

  factory Group.fromJson(Map<String, dynamic> json) {
    List<Link>? parseLinksHelper(dynamic list) {
      if (list is List) {
        return list.map((l) => Link.fromJson(l as Map<String, dynamic>)).toList();
      }
      return null;
    }

    List<Publication>? parsePublicationsHelper(dynamic list) {
      if (list is List) {
        return list.map((p) => Publication.fromJson(p as Map<String, dynamic>)).toList();
      }
      return null;
    }

    return Group(
      metadata: Metadata.fromJson(json[kKeyMetadata] as Map<String, dynamic>? ?? {}),
      links: parseLinksHelper(json[kKeyLinks]),
      publications: parsePublicationsHelper(json[kKeyPublications]),
      navigation: parseLinksHelper(json[kKeyNavigation]),
    );
  }
}

class OPDSFeed {
  final Metadata? metadata;
  final List<Link> links;
  final List<Publication>? publications;
  final List<Link>? navigation;
  final List<Group>? groups;
  final List<Group>? facets;
  final List<Map<String, dynamic>>? authentication;

  OPDSFeed({
    this.metadata,
    required this.links,
    this.publications,
    this.navigation,
    this.groups,
    this.facets,
    this.authentication,
  });

  factory OPDSFeed.fromJson(Map<String, dynamic> json) {
    List<Link> parseLinksHelper(dynamic list) {
      if (list is List) {
        return list.map((l) => Link.fromJson(l as Map<String, dynamic>)).toList();
      }
      return [];
    }

    List<Publication>? parsePublicationsHelper(dynamic list) {
      if (list is List) {
        return list.map((p) => Publication.fromJson(p as Map<String, dynamic>)).toList();
      }
      return null;
    }

    List<Group>? parseGroupsHelper(dynamic list) {
      if (list is List) {
        return list.map((g) => Group.fromJson(g as Map<String, dynamic>)).toList();
      }
      return null;
    }

    List<Group>? parseFacetsHelper(dynamic list) {
      if (list is List) {
        return list.map((item) {
          if (item is Map<String, dynamic>) {
            return Group.fromJson(item);
          }
          return Group(metadata: Metadata(title: item.toString()));
        }).toList();
      }
      return null;
    }

    List<Map<String, dynamic>>? parseAuthHelper(dynamic list) {
      if (list is List) {
        return list.map((a) => Map<String, dynamic>.from(a as Map)).toList();
      }
      return null;
    }

    return OPDSFeed(
      metadata: json[kKeyMetadata] != null ? Metadata.fromJson(json[kKeyMetadata] as Map<String, dynamic>) : null,
      links: parseLinksHelper(json[kKeyLinks]),
      publications: parsePublicationsHelper(json[kKeyPublications]),
      navigation: parseLinksHelper(json[kKeyNavigation]),
      groups: parseGroupsHelper(json[kKeyGroups]),
      facets: parseFacetsHelper(json[kKeyFacets]),
      authentication: parseAuthHelper(json[kKeyAuthentication]),
    );
  }
}
