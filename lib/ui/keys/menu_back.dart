// The system Back (a remote's Back on Android TV) closes an open menu.
// A MenuAnchor's menu is not a route, so the Back would go past it to the
// page below (TV: to the rail). Registered before the app's own handler
// (main.dart), this one is asked first.
//
// New in v2.

import 'package:flutter/widgets.dart';

class MenuBack with WidgetsBindingObserver {
  MenuBack._();
  static final MenuBack instance = MenuBack._();

  /// The open menus, the last opened last.
  final List<MenuController> _open = [];

  /// A menu's onOpen and onClose.
  void opened(MenuController menu) => _open
    ..remove(menu)
    ..add(menu);
  void closed(MenuController menu) => _open.remove(menu);

  /// The last menu opened closes; none open, the Back goes on.
  @override
  Future<bool> didPopRoute() async {
    final menu = _open.lastOrNull;
    if (menu == null) return false;
    _open.removeLast();
    menu.close();
    return true;
  }
}
