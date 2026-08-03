import 'package:flutter/material.dart';

import '../services/connectivity_service.dart';

class ConnectivityScope extends InheritedWidget {
  const ConnectivityScope({
    super.key,
    required this.service,
    required super.child,
  });

  final ConnectivityService service;

  static ConnectivityService of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<ConnectivityScope>();
    assert(scope != null, 'ConnectivityScope not found');
    return scope!.service;
  }

  static ConnectivityService read(BuildContext context) {
    final scope =
        context.getInheritedWidgetOfExactType<ConnectivityScope>();
    assert(scope != null, 'ConnectivityScope not found');
    return scope!.service;
  }

  @override
  bool updateShouldNotify(ConnectivityScope oldWidget) {
    return service != oldWidget.service;
  }
}
