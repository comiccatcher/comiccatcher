import 'package:xml/xml.dart';
import '../models/opds.dart';

// Helper function to resolve relative URLs
String _urlJoin(String base, String relative) {
  try {
    var resolved = Uri.parse(base).resolve(relative).toString();
    resolved = resolved.replaceAll('%7B', '{').replaceAll('%7D', '}');
    return resolved;
  } catch (_) {
    return relative;
  }
}

// Clean up Ubooquity relative and mutilated links
String _cleanSummary(String summary) {
  var clean = summary.trim();
  if (clean.contains('//')) {
    clean = clean.replaceAllMapped(
      RegExp(r'https?:<a\s+href="(?://|https?://)'),
      (match) => '<a href="https://',
    );
    clean = clean.replaceAll('href="//', 'href="https://');
    clean = clean.replaceAll('>//', '>https://');
  }
  return clean;
}

const List<String> kKavitaProgressIcons = ["⭘", "◔", "◑", "◐", "◕", "⬤"];

String _cleanKavitaTitle(String title) {
  var cleaned = title;
  for (final icon in kKavitaProgressIcons) {
    cleaned = cleaned.replaceAll(icon, '');
  }
  return cleaned.trim();
}

String? _getText(XmlElement element, String tagName) {
  for (final child in element.childElements) {
    if (child.name.local == tagName) {
      return child.innerText.trim();
    }
  }
  return null;
}

String? _getAttrib(XmlElement element, String attribName) {
  for (final attr in element.attributes) {
    if (attr.name.local == attribName) {
      return attr.value;
    }
  }
  return null;
}

class OPDSParser {
  /// Parses OPDS 1.2 XML string and maps it to a unified OPDSFeed.
  static OPDSFeed parseOPDS12(String xmlText, String sourceUrl) {
    XmlDocument document;
    try {
      document = XmlDocument.parse(xmlText);
    } catch (e) {
      throw FormatException('Failed to parse OPDS 1.2 XML: $e');
    }

    final root = document.rootElement;

    // Root level authors
    final rootAuthors = <Contributor>[];
    for (final child in root.childElements) {
      if (child.name.local == 'author') {
        for (final authorChild in child.childElements) {
          if (authorChild.name.local == 'name') {
            final text = authorChild.innerText.trim();
            if (text.isNotEmpty) {
              rootAuthors.add(Contributor(name: text));
            }
          }
        }
      }
    }

    final metadata = Metadata(
      title: _cleanKavitaTitle(_getText(root, 'title') ?? ''),
      subtitle: _getText(root, 'subtitle'),
      identifier: _getText(root, 'id'),
      authors: rootAuthors.isNotEmpty ? rootAuthors : null,
      conformsTo: const ['opds1_2'],
    );

    final links = <Link>[];
    final publications = <Publication>[];
    final navigation = <Link>[];
    final facetsRaw = <String, List<Link>>{};

    for (final child in root.childElements) {
      final tag = child.name.local;
      if (tag == 'totalResults') {
        metadata.numberOfItems = int.tryParse(child.innerText.trim());
      } else if (tag == 'itemsPerPage') {
        metadata.itemsPerPage = int.tryParse(child.innerText.trim());
      } else if (tag == 'startIndex') {
        final startIdx = int.tryParse(child.innerText.trim());
        if (startIdx != null) {
          final itemsPerPg = metadata.itemsPerPage ?? 1;
          metadata.currentPage = (startIdx ~/ itemsPerPg) + 1;
        }
      } else if (tag == 'icon' || tag == 'logo') {
        var href = child.innerText.trim();
        if (href.isNotEmpty) {
          if (href.startsWith('image/') || href.contains(';base64,')) {
            if (!href.startsWith('data:')) {
              href = 'data:$href';
            }
          } else {
            href = _urlJoin(sourceUrl, href);
          }
          links.add(Link(rel: tag, href: href));
        }
      } else if (tag == 'link') {
        final rel = child.getAttribute('rel');
        var href = child.getAttribute('href');
        final typeStr = child.getAttribute('type');
        final titleStr = child.getAttribute('title');

        if (rel != null && href != null) {
          if (href.startsWith('data:') || href.startsWith('image/') || href.contains(';base64,')) {
            if (!href.startsWith('data:')) {
              href = 'data:$href';
            }
          } else {
            href = _urlJoin(sourceUrl, href);
          }

          final thrCountStr = _getAttrib(child, 'count');
          final props = thrCountStr != null ? {kKeyCount: int.tryParse(thrCountStr)} : null;

          if (rel == kRelNext || rel == kRelPrevious || rel == kRelFirst || rel == kRelLast) {
            links.add(Link(rel: rel, href: href, type: typeStr, properties: props));
          } else if (rel == kRelSearch && typeStr == kTypeOpenSearch) {
            // Eagerly fetching search template will be handled by OPDSClient, keep templated: false
            links.add(Link(rel: rel, href: href, type: typeStr, templated: false));
          } else if (rel.contains('facet')) {
            var facetGroup = _getAttrib(child, kKeyFacetGroup) ?? 'Options';
            if (facetGroup.isEmpty) facetGroup = 'Options';

            final isActive = _getAttrib(child, kKeyActiveFacet) == 'true';
            final facetProps = props ?? <String, dynamic>{};
            if (isActive) facetProps[kKeyActive] = true;

            if (!facetsRaw.containsKey(facetGroup)) {
              facetsRaw[facetGroup] = [];
            }
            facetsRaw[facetGroup]!.add(Link(
              rel: rel,
              href: href,
              type: typeStr,
              title: titleStr,
              properties: facetProps.isNotEmpty ? facetProps : null,
            ));
          } else {
            links.add(Link(rel: rel, href: href, type: typeStr, title: titleStr, properties: props));
          }
        }
      } else if (tag == 'entry') {
        final entryTitleRaw = _getText(child, 'title') ?? '';
        final entryTitle = _cleanKavitaTitle(entryTitleRaw);
        final entrySubtitle = _getText(child, 'subtitle');
        var entryId = _getText(child, 'id');
        if (entryId != null && entryId.isNotEmpty) {
          entryId = _urlJoin(sourceUrl, entryId);
        }

        // Content / Summary
        String? entrySummary;
        for (final eChild in child.childElements) {
          final eTag = eChild.name.local;
          if (eTag == 'summary' || eTag == 'content') {
            final contentType = eChild.getAttribute('type') ?? 'text';
            if (contentType == 'xhtml') {
              final innerXml = eChild.children.map((node) => node.toString()).join().trim();
              entrySummary = innerXml.isNotEmpty ? innerXml : eChild.innerText.trim();
            } else {
              entrySummary = eChild.innerText.trim();
            }
            if (entrySummary.isNotEmpty) {
              entrySummary = _cleanSummary(entrySummary);
              break;
            }
          }
        }

        // PSE count element fallback
        String? entryPseCount = _getText(child, 'count');
        if (entryPseCount == null || entryPseCount.isEmpty) {
          for (final eChild in child.childElements) {
            if (eChild.name.local == 'count' && eChild.name.namespaceUri?.contains('vaemendis') == true) {
              entryPseCount = eChild.innerText.trim();
              break;
            }
          }
        }

        final entryAuthors = <Contributor>[];
        final entrySubjects = <String>[];
        String? entryLanguage;
        String? entryPublisher;
        String? entryIssued;
        String? entryPages = _getText(child, 'numberOfPages') ?? _getText(child, 'pages');
        String? entryBytes = _getText(child, 'numberOfBytes') ?? _getText(child, 'size');
        final entryRights = _getText(child, 'rights');

        for (final eChild in child.childElements) {
          final eTag = eChild.name.local;
          if (eTag == 'author') {
            final nameChilds = eChild.childElements.where((c) => c.name.local == 'name');
            if (nameChilds.isNotEmpty) {
              for (final nameChild in nameChilds) {
                final text = nameChild.innerText.trim();
                if (text.isNotEmpty) {
                  entryAuthors.add(Contributor(name: text));
                }
              }
            } else {
              final text = eChild.innerText.trim();
              if (text.isNotEmpty) {
                entryAuthors.add(Contributor(name: text));
              }
            }
          } else if (eTag == 'category') {
            final term = eChild.getAttribute('term');
            final label = eChild.getAttribute('label');
            if (label != null && label.isNotEmpty) {
              entrySubjects.add(label);
            } else if (term != null && term.isNotEmpty) {
              entrySubjects.add(term);
            }
          } else if (eTag == 'language') {
            entryLanguage = eChild.innerText.trim();
          } else if (eTag == 'publisher' || eTag == 'Publisher') {
            entryPublisher = eChild.innerText.trim();
          } else if (eTag == 'issued' || eTag == 'date' || eTag == 'issuedDate') {
            entryIssued = eChild.innerText.trim();
          } else if (eTag == 'pages' || eTag == 'numberOfPages') {
            entryPages = eChild.innerText.trim();
          } else if (eTag == 'size' || eTag == 'numberOfBytes') {
            entryBytes = eChild.innerText.trim();
          }
        }

        final entryDate = _getText(child, 'published') ?? entryIssued;

        var finalDescription = entrySummary;
        if (entryRights != null && entryRights.isNotEmpty) {
          if (finalDescription != null && finalDescription.isNotEmpty) {
            finalDescription = '$finalDescription \n\nRights: $entryRights';
          } else {
            finalDescription = 'Rights: $entryRights';
          }
        }

        final entryMetadata = Metadata(
          title: entryTitle,
          subtitle: entrySubtitle,
          identifier: entryId,
          description: finalDescription,
          published: entryDate,
          authors: entryAuthors.isNotEmpty ? entryAuthors : null,
          subject: entrySubjects.isNotEmpty ? entrySubjects : null,
          language: entryLanguage,
          publishers: entryPublisher != null ? [Contributor(name: entryPublisher)] : null,
          conformsTo: const ['opds1_2'],
          numberOfPages: entryPages != null ? int.tryParse(entryPages) : null,
          numberOfBytes: entryBytes != null ? int.tryParse(entryBytes) : null,
        );

        final entryLinks = <Link>[];
        final images = <Link>[];
        var isAcquisition = false;
        var isNavigation = false;
        final readingOrder = <Link>[];
        var hasSelf = false;
        BelongsTo? entryBelongsTo;

        for (final eChild in child.childElements) {
          if (eChild.name.local == 'link') {
            final rel = eChild.getAttribute('rel') ?? '';
            var href = eChild.getAttribute('href');
            final typeStr = eChild.getAttribute('type') ?? '';
            final titleStr = eChild.getAttribute('title');
            final length = eChild.getAttribute('length');
            final linkSize = length != null ? int.tryParse(length) : null;

            if (href != null && href.isNotEmpty) {
              href = _urlJoin(sourceUrl, href);

              // Workaround for Ubooquity bug
              if (href.contains('/opds/comicreader/')) {
                if (typeStr.toLowerCase().contains('image') || rel == 'http://vaemendis.net/opds-pse/stream') {
                  href = href.replaceAll('/opds/comicreader/', '/pagereader/');
                }
              }

              final thrCountStr = _getAttrib(eChild, 'count');
              final linkProps = thrCountStr != null ? {kKeyCount: int.tryParse(thrCountStr)} : null;

              if (rel == kRelSelf) {
                hasSelf = true;
                entryLinks.add(Link(rel: rel, href: href, type: typeStr, title: titleStr, properties: linkProps, size: linkSize));
              } else if (rel.startsWith('http://opds-spec.org/acquisition') || rel == 'http://vaemendis.net/opds-pse/stream') {
                isAcquisition = true;
                entryLinks.add(Link(rel: rel, href: href, type: typeStr, title: titleStr, properties: linkProps, size: linkSize));

                // PSE count
                final pseCountStr = _getAttrib(eChild, 'count');
                final pseCount = pseCountStr ?? entryPseCount;
                if (pseCount != null && pseCount.isNotEmpty) {
                  final pCount = int.tryParse(pseCount);
                  if (pCount != null) {
                    entryMetadata.numberOfPages = pCount;
                  }
                }

                final hasRawPlaceholder = href.contains('{pageNumber}');
                final hasEncodedPlaceholder = href.contains('%7BpageNumber%7D');
                if (pseCount != null && (hasRawPlaceholder || hasEncodedPlaceholder)) {
                  final placeholder = hasRawPlaceholder ? '{pageNumber}' : '%7BpageNumber%7D';
                  final pCount = int.tryParse(pseCount);
                  if (pCount != null) {
                    for (var i = 0; i < pCount; i++) {
                      var pageHref = href.replaceAll(placeholder, i.toString());
                      pageHref = pageHref
                          .replaceAll('{maxWidth}', '1600')
                          .replaceAll('%7BmaxWidth%7D', '1600')
                          .replaceAll('{width}', '1600')
                          .replaceAll('%7Bwidth%7D', '1600');
                      readingOrder.add(Link(href: pageHref, type: typeStr));
                    }
                  }
                }
              } else if (rel.contains('image') || rel.contains('thumbnail')) {
                images.add(Link(rel: rel, href: href, type: typeStr, size: linkSize));
              } else if (rel == kRelStart || rel == kRelSubsection || rel == 'http://opds-spec.org/sort' || rel == 'http://opds-spec.org/facet' || rel.contains('/sort/')) {
                isNavigation = true;
                entryLinks.add(Link(rel: rel, href: href, type: typeStr, title: titleStr, properties: linkProps, size: linkSize));
              } else if (rel == 'http://vaemendis.net/opds-ps/shelf' || rel == 'collection') {
                var seriesName = titleStr;
                if (seriesName != null) {
                  if (seriesName.startsWith('Series: ')) {
                    seriesName = seriesName.replaceFirst('Series: ', '');
                  }
                  entryBelongsTo ??= BelongsTo(series: []);
                  entryBelongsTo.series!.add(Collection(
                    name: seriesName,
                    links: [Link(rel: kRelSubsection, href: href, type: typeStr)],
                  ));
                }
              } else {
                entryLinks.add(Link(rel: rel, href: href, type: typeStr, title: titleStr, properties: linkProps, size: linkSize));
              }
            }
          }
        }

        if (!hasSelf) {
          String? selfCandidate;
          for (final l in entryLinks) {
            if (l.rel == kRelAlternate) {
              selfCandidate = l.href;
              break;
            }
          }
          if (selfCandidate == null && entryId != null && (entryId.startsWith('http') || entryId.contains('/'))) {
            selfCandidate = entryId;
          }
          if (selfCandidate != null) {
            entryLinks.add(Link(rel: kRelSelf, href: selfCandidate, type: 'application/atom+xml;type=entry'));
          }
        }

        if (isAcquisition || readingOrder.isNotEmpty) {
          publications.add(Publication(
            metadata: entryMetadata,
            links: entryLinks,
            images: images,
            readingOrder: readingOrder.isNotEmpty ? readingOrder : null,
            belongsTo: entryBelongsTo,
          ));
        } else if (isNavigation || entryLinks.isNotEmpty) {
          String? navHref;
          String? navType;
          var navTitle = entryTitle;

          for (final l in entryLinks) {
            final relStr = l.rel?.toString() ?? '';
            if (l.rel == kRelStart || l.rel == kRelSubsection || l.rel == 'http://opds-spec.org/sort' || l.rel == 'http://opds-spec.org/facet' || relStr.contains('/sort/')) {
              navHref = l.href;
              navType = l.type;
              if (l.properties != null && l.properties!.containsKey(kKeyCount)) {
                navTitle = '$entryTitle (${l.properties![kKeyCount]})';
              }
              break;
            }
          }

          if (navHref == null && entryLinks.isNotEmpty) {
            for (final l in entryLinks) {
              final relStr = l.rel?.toString().toLowerCase() ?? '';
              if (!relStr.contains('image') && !relStr.contains('thumbnail')) {
                navHref = l.href;
                navType = l.type;
                break;
              }
            }
          }

          if (navHref != null) {
            var isFakeFacet = false;
            var facetGroup = 'Options';

            // 1. Prefix based detection (Codex style)
            if (entryTitle.startsWith('➠') || entryTitle.contains('Order By')) {
              isFakeFacet = true;
              facetGroup = 'Order By';
              navTitle = entryTitle.replaceAll('➠', '').replaceAll('Order By:', '').replaceAll('Order By', '').trim();
            } else if (entryTitle.startsWith('⇕') || entryTitle.contains('Order ')) {
              isFakeFacet = true;
              facetGroup = 'Direction';
              navTitle = entryTitle.replaceAll('⇕', '').replaceAll('Order Reverse', '').replaceAll('Order:', '').replaceAll('Order', '').trim();
            } else if (entryTitle.startsWith('⌗') || entryTitle.contains('Filter')) {
              isFakeFacet = true;
              facetGroup = 'Filter';
              navTitle = entryTitle.replaceAll('⌗', '').replaceAll('Filter:', '').replaceAll('Filter', '').trim();
            }

            // 2. URL based detection
            if (!isFakeFacet) {
              try {
                final sourceUri = Uri.parse(sourceUrl);
                final navUri = Uri.parse(navHref);
                if (sourceUri.path == navUri.path) {
                  final params = navUri.queryParameters;
                  if (params.containsKey('orderBy') || params.containsKey('orderReverse') || params.containsKey('filter') || params.containsKey('facet')) {
                    isFakeFacet = true;
                    if (params.containsKey('orderBy')) {
                      facetGroup = 'Order By';
                    } else if (params.containsKey('orderReverse')) {
                      facetGroup = 'Direction';
                    }
                  }
                }
              } catch (_) {}
            }

            if (isFakeFacet) {
              if (!facetsRaw.containsKey(facetGroup)) {
                facetsRaw[facetGroup] = [];
              }

              var isActive = false;
              try {
                final sourceUri = Uri.parse(sourceUrl);
                final navUri = Uri.parse(navHref);
                final sourceParams = sourceUri.queryParameters;
                final navParams = navUri.queryParameters;

                if (navParams.isNotEmpty) {
                  var matchCount = 0;
                  for (final entry in navParams.entries) {
                    if (sourceParams.containsKey(entry.key) && sourceParams[entry.key] == entry.value) {
                      matchCount++;
                    }
                  }
                  if (matchCount == navParams.length) {
                    isActive = true;
                  }
                }
              } catch (_) {}

              final props = isActive ? {kKeyActive: true} : null;
              facetsRaw[facetGroup]!.add(Link(
                rel: kRelFacet,
                href: navHref,
                type: navType,
                title: navTitle,
                properties: props,
              ));
            } else if (entryTitle.startsWith('⌂') || entryTitle.toLowerCase() == 'start of catalog') {
              // Skip redundant catalog home entry
            } else {
              final navProps = <String, dynamic>{kKeyIdentifier: entryId};
              if (images.isNotEmpty) {
                navProps[kRelThumbnail] = images.first.href;
              }
              navigation.add(Link(
                rel: kRelSubsection,
                href: navHref,
                type: navType,
                title: navTitle,
                properties: navProps,
              ));
            }
          }
        }
      }
    }

    final dedupedNav = <Link>[];
    final seenNav = <String>{};
    for (final n in navigation) {
      final key = '${n.title ?? ''}||${n.href ?? ''}';
      if (!seenNav.contains(key)) {
        seenNav.add(key);
        dedupedNav.add(n);
      }
    }

    final facets = <Group>[];
    for (final entry in facetsRaw.entries) {
      final groupName = entry.key;
      final groupLinks = entry.value;

      final seenLinks = <String>{};
      final dedupedGroupLinks = <Link>[];
      for (final l in groupLinks) {
        final key = '${l.title ?? ''}||${l.href ?? ''}';
        if (!seenLinks.contains(key)) {
          seenLinks.add(key);
          dedupedGroupLinks.add(l);
        }
      }

      facets.add(Group(
        metadata: Metadata(title: groupName),
        links: dedupedGroupLinks,
      ));
    }

    return OPDSFeed(
      metadata: metadata,
      links: links,
      publications: publications.isNotEmpty ? publications : null,
      navigation: dedupedNav.isNotEmpty ? dedupedNav : null,
      facets: facets.isNotEmpty ? facets : null,
    );
  }

  /// Parses OPDS 2.0 JSON map and maps it to a unified OPDSFeed.
  static OPDSFeed parseOPDS2(Map<String, dynamic> jsonMap, String sourceUrl) {
    // Codex places facet navigations into 'groups'.
    // We promote these groups to feed.facets, and strip them out of feed.groups.
    if (jsonMap.containsKey('groups') && jsonMap['groups'] is List) {
      final groups = jsonMap['groups'] as List<dynamic>;
      final newGroups = <dynamic>[];
      final newFacets = <dynamic>[];

      for (final g in groups) {
        if (g is Map<String, dynamic>) {
          var isFacetGroup = false;
          if (g.containsKey('navigation') && g['navigation'] is List) {
            final navList = g['navigation'] as List<dynamic>;
            for (final n in navList) {
              if (n is Map<String, dynamic>) {
                final rel = n['rel'];
                if (rel == 'http://opds-spec.org/facet' || (rel is List && rel.contains('http://opds-spec.org/facet'))) {
                  isFacetGroup = true;
                  break;
                }
              }
            }
          }

          if (isFacetGroup) {
            // Clean up the title if it starts with a special character (Codex style)
            if (g.containsKey('metadata') && g['metadata'] is Map<String, dynamic>) {
              final metadata = g['metadata'] as Map<String, dynamic>;
              if (metadata.containsKey('title')) {
                var title = metadata['title'].toString();
                title = title.replaceAll('⏿ ', '').replaceAll('⬄ ', '').replaceAll('⇕ ', '').trim();
                metadata['title'] = title;
              }
            }
            newFacets.add(g);
          } else {
            newGroups.add(g);
          }
        } else {
          newGroups.add(g);
        }
      }

      jsonMap['groups'] = newGroups.isNotEmpty ? newGroups : null;

      if (newFacets.isNotEmpty) {
        if (jsonMap.containsKey('facets') && jsonMap['facets'] is List) {
          (jsonMap['facets'] as List).addAll(newFacets);
        } else {
          jsonMap['facets'] = newFacets;
        }
      }
    }

    return OPDSFeed.fromJson(jsonMap);
  }
}
