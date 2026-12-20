// XML access with Python ElementTree semantics, for ports of code that
// parses XML with xml.etree.ElementTree.
//
// port: CPython 3.14 Lib/xml/etree/ElementTree.py (.text/.tail, get,
//       tostring(method="html"))
//
// `.text` is the text before the first child element and `.tail` the text
// after an element, with comments and processing instructions skipped (the
// default TreeBuilder drops them). Line endings are normalised as expat
// does. Known differences: undefined entities and unbound prefixes, which
// Python rejects, are accepted; attribute-value whitespace is not
// normalised.

import 'package:xml/xml.dart';

const String _nsXml = 'http://www.w3.org/XML/1998/namespace';

/// Python `xml.etree.ElementTree.HTML_EMPTY`.
const Set<String> _htmlEmpty = {
  'area',
  'base',
  'basefont',
  'br',
  'col',
  'embed',
  'frame',
  'hr',
  'img',
  'input',
  'isindex',
  'link',
  'meta',
  'param',
  'source',
  'track',
  'wbr',
};

/// Python `xml.etree.ElementTree._namespace_map` (well-known prefixes).
const Map<String, String> _wellKnownPrefixes = {
  _nsXml: 'xml',
  'http://www.w3.org/1999/xhtml': 'html',
  'http://www.w3.org/1999/02/22-rdf-syntax-ns#': 'rdf',
  'http://schemas.xmlsoap.org/wsdl/': 'wsdl',
  'http://www.w3.org/2001/XMLSchema': 'xs',
  'http://www.w3.org/2001/XMLSchema-instance': 'xsi',
  'http://purl.org/dc/elements/1.1/': 'dc',
};

XmlElement etParse(String text) {
  // XML end-of-line handling, as expat does before ElementTree sees text.
  final normalised = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  try {
    return XmlDocument.parse(normalised, entityMapping: const XmlDefaultEntityMapping.xml()).rootElement;
  } on XmlException catch (e) {
    throw FormatException('Failed to parse XML: $e');
  } on StateError catch (e) {
    throw FormatException('Failed to parse XML: $e');
  }
}

/// Namespace URI bound to [prefix] (null = default namespace) at [node].
String? _lookupNamespace(XmlNode? node, String? prefix) {
  final declName = prefix == null ? 'xmlns' : 'xmlns:$prefix';
  for (var n = node; n != null; n = n.parent) {
    if (n is XmlElement) {
      for (final a in n.attributes) {
        if (a.name.qualified == declName) return a.value.isEmpty ? null : a.value;
      }
    }
  }
  if (prefix == 'xml') return _nsXml;
  return null;
}

String? etElementNs(XmlElement e) => _lookupNamespace(e, e.name.prefix);

/// ElementTree's tag: `{uri}local` or `local`.
String etTag(XmlElement e) {
  final ns = etElementNs(e);
  return ns == null ? e.name.local : '{$ns}${e.name.local}';
}

bool _isNsDecl(XmlAttribute a) => a.name.qualified == 'xmlns' || a.name.prefix == 'xmlns';

String? _attrNs(XmlAttribute a) => a.name.prefix == null ? null : _lookupNamespace(a.parent, a.name.prefix);

/// Python `elem.get(name)`: an attribute without a namespace.
String? etGet(XmlElement e, String name) {
  for (final a in e.attributes) {
    if (a.name.prefix == null && a.name.local == name) return a.value;
  }
  return null;
}

/// Python `_get_attrib(elem, name, ns_uri)`: namespaced first, then plain.
String? etGetAttrib(XmlElement e, String name, String nsUri) {
  for (final a in e.attributes) {
    if (_isNsDecl(a) || a.name.prefix == null) continue;
    if (a.name.local == name && _attrNs(a) == nsUri) return a.value;
  }
  return etGet(e, name);
}

Iterable<XmlElement> etChildren(XmlElement e) => e.children.whereType<XmlElement>();

String etLocal(XmlElement e) => e.name.local;

/// Text content of consecutive text/CDATA nodes, skipping comments and
/// processing instructions; null when empty (ElementTree `.text`/`.tail`).
String? _collectText(Iterable<XmlNode> nodes) {
  final buf = StringBuffer();
  for (final n in nodes) {
    if (n is XmlElement) break;
    if (n is XmlText || n is XmlCDATA) buf.write(n.value);
  }
  return buf.isEmpty ? null : buf.toString();
}

/// ElementTree `elem.text`.
String? etText(XmlElement e) => _collectText(e.children);

/// ElementTree `elem.tail`.
String? etTail(XmlElement e) {
  final siblings = e.parent?.children;
  if (siblings == null) return null;
  return _collectText(siblings.skip(siblings.indexOf(e) + 1));
}

/// Python `_get_text(elem, tag)`: text of the first child with that local name.
String? etGetText(XmlElement e, String tag) {
  for (final c in etChildren(e)) {
    if (etLocal(c) == tag) return etText(c);
  }
  return null;
}

// ---------------------------------------------------------------------------
// ElementTree HTML serialisation (tostring(..., method="html")) of an XHTML
// node whose tags have had their namespaces stripped.
// ---------------------------------------------------------------------------

String _escapeCdata(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

String _escapeAttribHtml(String s) => s.replaceAll('&', '&amp;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

String etSerializeHtml(XmlElement root) {
  // Prefixes for namespaced attributes, numbered as ElementTree does.
  final prefixes = <String, String>{};
  String qname(XmlAttribute a) {
    final ns = _attrNs(a);
    if (ns == null) return a.name.local;
    final known = _wellKnownPrefixes[ns];
    final prefix = prefixes[ns] ?? known ?? 'ns${prefixes.length}';
    if (prefix != 'xml') prefixes[ns] = prefix;
    return '$prefix:${a.name.local}';
  }

  final elements = [root, ...root.descendants.whereType<XmlElement>()];
  final attrNames = <XmlAttribute, String>{};
  for (final e in elements) {
    for (final a in e.attributes) {
      if (!_isNsDecl(a)) attrNames[a] = qname(a);
    }
  }

  final out = StringBuffer();
  void write(XmlElement e, bool top) {
    final tag = etLocal(e);
    out.write('<$tag');
    if (top) {
      final decls = prefixes.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
      for (final d in decls) {
        out.write(' xmlns:${d.value}="${_escapeAttribHtml(d.key)}"');
      }
    }
    for (final a in e.attributes) {
      if (_isNsDecl(a)) continue;
      out.write(' ${attrNames[a]}="${_escapeAttribHtml(a.value)}"');
    }
    out.write('>');
    final ltag = tag.toLowerCase();
    final text = etText(e);
    if (text != null) out.write(ltag == 'script' || ltag == 'style' ? text : _escapeCdata(text));
    for (final c in etChildren(e)) {
      write(c, false);
    }
    if (!_htmlEmpty.contains(ltag)) out.write('</$tag>');
    final tail = etTail(e);
    if (tail != null) out.write(_escapeCdata(tail));
  }

  write(root, true);
  return out.toString();
}
