// OPDS 2.0 data model.
//
// port: models/opds.py (pydantic models: Link, Contributor, Collection,
//       BelongsTo, Presentation, Metadata, Publication, Group, OPDSFeed)
//
// Parsing follows the pydantic models' normalisation:
// - contributor fields accept a string, an object, or a list of either;
// - belongsTo accepts a bare string (a series name) and single entries;
// - artists whose role is "coverartist" move to coverArtist;
// - unknown keys are kept in `extras` (pydantic `extra='allow'`).
//
// `toJson()` reproduces pydantic's `model_dump(mode="json")`, including
// null fields and extras, so models can be compared with the golden fixtures.

import '../util/py_compat.dart';
import 'coerce.dart';

const String kRoleCoverArtistLower = 'coverartist';
const String kDivinaMarker = 'divina';
const String kImageMimePrefix = 'image/';

/// A link object (`href`, `rel`, `type`, ...).
class Link {
  final String? href;
  final String? type;

  /// A single rel string or a list of them, as in the source JSON.
  final Object? rel;
  final String? title;
  final bool? templated;
  final Map<String, dynamic>? properties;
  final int? size;
  final Map<String, dynamic> extras;

  const Link({
    this.href,
    this.type,
    this.rel,
    this.title,
    this.templated = false,
    this.properties,
    this.size,
    this.extras = const {},
  });

  static const Set<String> _declared = {'href', 'type', 'rel', 'title', 'templated', 'properties', 'size'};

  static Link? fromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    return Link(
      href: asStr(m['href']),
      type: asStr(m['type']),
      rel: asStrOrStrList(m['rel']),
      title: asStr(m['title']),
      // Default False only when the key is absent; an explicit null stays null.
      templated: m.containsKey('templated') ? asBool(m['templated']) : false,
      properties: asMap(m['properties']),
      size: asInt(m['size']),
      extras: extrasOf(m, _declared),
    );
  }

  /// The rel values as a list.
  List<String> get rels {
    final r = rel;
    if (r is String) return [r];
    if (r is List) return r.whereType<String>().toList();
    return const [];
  }

  bool hasRel(String r) => rels.contains(r);

  Map<String, dynamic> toJson() => {
        'href': href,
        'type': type,
        'rel': rel,
        'title': title,
        'templated': templated,
        'properties': properties,
        'size': size,
        ...extras,
      };
}

/// A person or organisation credited on a publication.
class Contributor {
  final String name;
  final String? sortAs;
  final String? role;
  final List<Link>? links;
  final Map<String, dynamic> extras;

  const Contributor({required this.name, this.sortAs, this.role, this.links, this.extras = const {}});

  static const Set<String> _declared = {'name', 'sortAs', 'role', 'links'};

  static Contributor _fromMap(Map<String, dynamic> m) => Contributor(
        name: asStr(m['name']) ?? '',
        sortAs: asStr(m['sortAs']),
        role: asStr(m['role']),
        links: asList(m['links'], Link.fromJson),
        extras: extrasOf(m, _declared),
      );

  /// One contributor entry: a string, an object with `name`, or an object
  /// without it (named after its `title`, `label`, or its Python repr).
  static Contributor fromEntry(Object? item) {
    if (item is String) return Contributor(name: item);
    if (item is Map) {
      final m = Map<String, dynamic>.from(item);
      if (m.containsKey('name')) return _fromMap(m);
      return Contributor(name: pyStr(pyOr(pyOr(m['title'], m['label']), m)));
    }
    return Contributor(name: pyStr(item));
  }

  /// A contributor field: null, a single entry, or a list of entries.
  static List<Contributor>? listFromJson(Object? v) {
    if (v == null) return null;
    final items = v is List ? v : [v];
    return items.map(fromEntry).toList();
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'sortAs': sortAs,
        'role': role,
        'links': links?.map((l) => l.toJson()).toList(),
        ...extras,
      };
}

/// A series or collection a publication belongs to.
class Collection {
  final String name;
  final String? sortAs;
  final String? identifier;

  /// Position in the series: a double, or a string (e.g. "1a").
  final Object? position;
  final int? numberOfItems;
  final List<Link>? links;
  final Map<String, dynamic> extras;

  const Collection({
    required this.name,
    this.sortAs,
    this.identifier,
    this.position,
    this.numberOfItems,
    this.links,
    this.extras = const {},
  });

  static const Set<String> _declared = {'name', 'sortAs', 'identifier', 'position', 'numberOfItems', 'links'};

  /// Parses a collection object; entries without a name are rejected.
  static Collection? fromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final name = asStr(m['name']);
    if (name == null) return null;
    return Collection(
      name: name,
      sortAs: asStr(m['sortAs']),
      identifier: asStr(m['identifier']),
      position: asFloatOrStr(m['position']),
      numberOfItems: asInt(m['numberOfItems']),
      links: asList(m['links'], Link.fromJson),
      extras: extrasOf(m, _declared),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'sortAs': sortAs,
        'identifier': identifier,
        'position': position,
        'numberOfItems': numberOfItems,
        'links': links?.map((l) => l.toJson()).toList(),
        ...extras,
      };
}

/// The series and collections a publication belongs to.
class BelongsTo {
  final List<Collection>? series;
  final List<Collection>? collection;
  final Map<String, dynamic> extras;

  const BelongsTo({this.series, this.collection, this.extras = const {}});

  static const Set<String> _declared = {'series', 'collection'};

  /// Accepts a bare string (a series name), and single entries or strings
  /// within `series` / `collection`.
  static BelongsTo? fromJson(Object? json) {
    if (json is String) return BelongsTo(series: [Collection(name: json)]);
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);

    List<Collection>? standardize(Object? val) {
      if (!pyTruthy(val)) return asList(val, Collection.fromJson);
      final items = val is List ? val : [val];
      return items.map((item) => item is String ? Collection(name: item) : Collection.fromJson(item))
          .whereType<Collection>()
          .toList();
    }

    return BelongsTo(
      series: standardize(m['series']),
      collection: standardize(m['collection']),
      extras: extrasOf(m, _declared),
    );
  }

  Map<String, dynamic> toJson() => {
        'series': series?.map((c) => c.toJson()).toList(),
        'collection': collection?.map((c) => c.toJson()).toList(),
        ...extras,
      };
}

/// Rendering hints (`layout`, `orientation`, `spread`, `fit`, ...).
class Presentation {
  final String? layout;
  final String? orientation;
  final String? spread;
  final bool? clipped;
  final String? fit;
  final Map<String, dynamic> extras;

  const Presentation({this.layout, this.orientation, this.spread, this.clipped, this.fit, this.extras = const {}});

  static const Set<String> _declared = {'layout', 'orientation', 'spread', 'clipped', 'fit'};

  static Presentation? fromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    return Presentation(
      layout: asStr(m['layout']),
      orientation: asStr(m['orientation']),
      spread: asStr(m['spread']),
      clipped: asBool(m['clipped']),
      fit: asStr(m['fit']),
      extras: extrasOf(m, _declared),
    );
  }

  Map<String, dynamic> toJson() => {
        'layout': layout,
        'orientation': orientation,
        'spread': spread,
        'clipped': clipped,
        'fit': fit,
        ...extras,
      };
}

/// Contributor role fields, in the order pydantic declares them.
enum ContributorRole {
  author('author'),
  translator('translator'),
  editor('editor'),
  artist('artist'),
  coverArtist('coverArtist', aliases: ['coverArtist', 'cover_artist']),
  illustrator('illustrator'),
  letterer('letterer'),
  penciler('penciler', aliases: ['penciler', 'penciller']),
  colorist('colorist'),
  inker('inker'),
  contributor('contributor'),
  publisher('publisher'),
  imprint('imprint');

  /// Field name in dumps.
  final String key;

  /// JSON keys accepted on input, in priority order.
  final List<String> aliases;

  const ContributorRole(this.key, {List<String>? aliases}) : aliases = aliases ?? const [];

  List<String> get inputKeys => aliases.isEmpty ? [key] : aliases;
}

/// Feed, group, or publication metadata.
class Metadata {
  final String? title;
  final String? subtitle;
  final String? identifier;

  /// Contributors by role. Absent roles are not in the map.
  final Map<ContributorRole, List<Contributor>> contributors;

  final String? description;
  final String? published;

  /// A string, or a list of strings and subject objects, as in the JSON.
  final Object? subject;
  final Object? language;
  final String? modified;
  final Object? conformsTo;
  final int? numberOfBytes;
  final BelongsTo? belongsTo;
  final Presentation? presentation;
  final int? numberOfItems;
  final int? itemsPerPage;
  final int? currentPage;
  final int? numberOfPages;
  final Map<String, dynamic> extras;

  const Metadata({
    this.title,
    this.subtitle,
    this.identifier,
    this.contributors = const {},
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
    this.extras = const {},
  });

  /// Declared non-contributor fields. Contributor keys are added per feed:
  /// only the alias actually used counts as declared, so an unused second
  /// alias is kept as an extra, as pydantic does.
  static const Set<String> _declared = {
    'title', 'subtitle', 'identifier', 'description', 'published', 'subject', 'language', 'modified',
    'conformsTo', 'numberOfBytes', 'belongsTo', 'presentation', 'numberOfItems', 'itemsPerPage',
    'currentPage', 'numberOfPages',
  };

  static Metadata? fromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);

    final contributors = <ContributorRole, List<Contributor>>{};
    final consumed = {..._declared};
    for (final role in ContributorRole.values) {
      final key = role.inputKeys.firstWhere(m.containsKey, orElse: () => '');
      if (key.isEmpty) continue;
      consumed.add(key);
      final list = Contributor.listFromJson(m[key]);
      if (list != null) contributors[role] = list;
    }
    _conflateCoverArtists(contributors);

    return Metadata(
      title: asStr(m['title']),
      subtitle: asStr(m['subtitle']),
      identifier: asStr(m['identifier']),
      contributors: contributors,
      description: asStr(m['description']),
      published: asStr(m['published']),
      subject: m['subject'],
      language: asStrOrStrList(m['language']),
      modified: asStr(m['modified']),
      conformsTo: asStrOrStrList(m['conformsTo']),
      numberOfBytes: asInt(m['numberOfBytes']),
      belongsTo: BelongsTo.fromJson(m['belongsTo']),
      presentation: Presentation.fromJson(m['presentation']),
      numberOfItems: asInt(m['numberOfItems']),
      itemsPerPage: asInt(m['itemsPerPage']),
      currentPage: asInt(m['currentPage']),
      numberOfPages: asInt(m['numberOfPages']),
      extras: extrasOf(m, consumed),
    );
  }

  /// Moves artists with role "CoverArtist" to the coverArtist list.
  static void _conflateCoverArtists(Map<ContributorRole, List<Contributor>> c) {
    final artists = c[ContributorRole.artist];
    if (artists == null || artists.isEmpty) return;
    final moved = artists.where((a) => a.role?.toLowerCase() == kRoleCoverArtistLower).toList();
    if (moved.isEmpty) return;
    final rest = artists.where((a) => a.role?.toLowerCase() != kRoleCoverArtistLower).toList();
    if (rest.isEmpty) {
      c.remove(ContributorRole.artist);
    } else {
      c[ContributorRole.artist] = rest;
    }
    c[ContributorRole.coverArtist] = [...?c[ContributorRole.coverArtist], ...moved];
  }

  /// Contributors for [role], or null if absent.
  List<Contributor>? operator [](ContributorRole role) => contributors[role];

  Map<String, dynamic> toJson() => {
        'title': title,
        'subtitle': subtitle,
        'identifier': identifier,
        for (final r in ContributorRole.values) r.key: contributors[r]?.map((c) => c.toJson()).toList(),
        'description': description,
        'published': published,
        'subject': subject,
        'language': language,
        'modified': modified,
        'conformsTo': conformsTo,
        'numberOfBytes': numberOfBytes,
        'belongsTo': belongsTo?.toJson(),
        'presentation': presentation?.toJson(),
        'numberOfItems': numberOfItems,
        'itemsPerPage': itemsPerPage,
        'currentPage': currentPage,
        'numberOfPages': numberOfPages,
        ...extras,
      };
}

/// A publication (book, comic issue).
class Publication {
  final Metadata? metadata;
  final List<Link>? links;
  final List<Link>? images;
  final List<Link>? readingOrder;
  final List<Link>? resources;
  final List<Link>? actions;
  final BelongsTo? belongsTo;
  final Map<String, dynamic> extras;

  const Publication({
    this.metadata,
    this.links,
    this.images,
    this.readingOrder,
    this.resources,
    this.actions,
    this.belongsTo,
    this.extras = const {},
  });

  static const Set<String> _declared = {
    'metadata', 'links', 'images', 'readingOrder', 'resources', 'actions', 'belongsTo',
  };

  static Publication? fromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    return Publication(
      metadata: Metadata.fromJson(m['metadata']),
      links: asList(m['links'], Link.fromJson),
      images: asList(m['images'], Link.fromJson),
      readingOrder: asList(m['readingOrder'], Link.fromJson),
      resources: asList(m['resources'], Link.fromJson),
      actions: asList(m['actions'], Link.fromJson),
      belongsTo: BelongsTo.fromJson(m['belongsTo']),
      extras: extrasOf(m, _declared),
    );
  }

  /// Top-level `id` (an extra field) if set, else `metadata.identifier`.
  String get identifier {
    final raw = extras['id'];
    if (pyTruthy(raw)) return pyStr(raw);
    final id = metadata?.identifier;
    if (pyTruthy(id)) return id!;
    return '';
  }

  /// Whether this is an image-based (DiViNa) publication: declared via
  /// conformsTo, or inferred from an image first entry in readingOrder.
  bool get isDivina {
    final conforms = metadata?.conformsTo;
    if (conforms is String && conforms.contains(kDivinaMarker)) return true;
    if (conforms is List && conforms.any((c) => pyStr(c).contains(kDivinaMarker))) return true;

    final ro = readingOrder;
    if (ro != null && ro.isNotEmpty) {
      final t = ro.first.type;
      if (t != null && t.toLowerCase().contains(kImageMimePrefix)) return true;
    }
    return false;
  }

  /// `metadata.belongsTo`, falling back to the publication-level `belongsTo`.
  BelongsTo? get effectiveBelongsTo => metadata?.belongsTo ?? belongsTo;

  Map<String, dynamic> toJson() => {
        'metadata': metadata?.toJson(),
        'links': links?.map((l) => l.toJson()).toList(),
        'images': images?.map((l) => l.toJson()).toList(),
        'readingOrder': readingOrder?.map((l) => l.toJson()).toList(),
        'resources': resources?.map((l) => l.toJson()).toList(),
        'actions': actions?.map((l) => l.toJson()).toList(),
        'belongsTo': belongsTo?.toJson(),
        ...extras,
      };
}

/// A group within a feed (also used for facet groups).
class Group {
  final Metadata metadata;
  final List<Link>? links;
  final List<Publication>? publications;
  final List<Link>? navigation;
  final Map<String, dynamic> extras;

  const Group({required this.metadata, this.links, this.publications, this.navigation, this.extras = const {}});

  static const Set<String> _declared = {'metadata', 'links', 'publications', 'navigation'};

  /// Parses a group; one without a metadata object is rejected.
  static Group? fromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final metadata = Metadata.fromJson(m['metadata']);
    if (metadata == null) return null;
    return Group(
      metadata: metadata,
      links: asList(m['links'], Link.fromJson),
      publications: asList(m['publications'], Publication.fromJson),
      navigation: asList(m['navigation'], Link.fromJson),
      extras: extrasOf(m, _declared),
    );
  }

  Map<String, dynamic> toJson() => {
        'metadata': metadata.toJson(),
        'links': links?.map((l) => l.toJson()).toList(),
        'publications': publications?.map((p) => p.toJson()).toList(),
        'navigation': navigation?.map((l) => l.toJson()).toList(),
        ...extras,
      };
}

/// An OPDS 2.0 feed.
class OPDSFeed {
  final Metadata? metadata;
  final List<Link> links;
  final List<Publication>? publications;
  final List<Link>? navigation;
  final List<Group>? groups;

  /// Facet groups. Entries that are not valid groups stay raw maps, as in
  /// the Python model's `Union[Group, Dict]`.
  final List<Object>? facets;
  final List<Map<String, dynamic>>? authentication;
  final Map<String, dynamic> extras;

  const OPDSFeed({
    this.metadata,
    this.links = const [],
    this.publications,
    this.navigation,
    this.groups,
    this.facets,
    this.authentication,
    this.extras = const {},
  });

  static const Set<String> _declared = {
    'metadata', 'links', 'publications', 'navigation', 'groups', 'facets', 'authentication',
  };

  static OPDSFeed fromJson(Map<String, dynamic> m) {
    return OPDSFeed(
      metadata: Metadata.fromJson(m['metadata']),
      links: asList(m['links'], Link.fromJson) ?? const [],
      publications: asList(m['publications'], Publication.fromJson),
      navigation: asList(m['navigation'], Link.fromJson),
      groups: asList(m['groups'], Group.fromJson),
      facets: asList<Object>(m['facets'], (f) => Group.fromJson(f) ?? asMap(f)),
      authentication: asList(m['authentication'], asMap),
      extras: extrasOf(m, _declared),
    );
  }

  /// A copy with different top-level links (e.g. resolved search templates).
  OPDSFeed copyWithLinks(List<Link> newLinks) => OPDSFeed(
        metadata: metadata,
        links: newLinks,
        publications: publications,
        navigation: navigation,
        groups: groups,
        facets: facets,
        authentication: authentication,
        extras: extras,
      );

  /// Facets that parsed as groups.
  List<Group> get facetGroups => facets?.whereType<Group>().toList() ?? const [];

  Map<String, dynamic> toJson() => {
        'metadata': metadata?.toJson(),
        'links': links.map((l) => l.toJson()).toList(),
        'publications': publications?.map((p) => p.toJson()).toList(),
        'navigation': navigation?.map((l) => l.toJson()).toList(),
        'groups': groups?.map((g) => g.toJson()).toList(),
        'facets': facets?.map((f) => f is Group ? f.toJson() : f).toList(),
        'authentication': authentication,
        ...extras,
      };
}
