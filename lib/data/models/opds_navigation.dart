import 'package:comiccatcher_flutter/data/models/opds.dart';

enum NavEntryType {
  feed,
  searchRoot,
  detail,
}

class NavigationEntry {
  final NavEntryType type;
  final String title;
  final String? url;
  final String? icon;
  final Publication? publication;
  final String? coverUrl;

  NavigationEntry({
    required this.type,
    required this.title,
    this.url,
    this.icon,
    this.publication,
    this.coverUrl,
  });
}
