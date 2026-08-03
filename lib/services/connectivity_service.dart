import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Monitors network connectivity and exposes a simple online/offline stream.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final _controller = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _online = true;
  bool _started = false;

  bool get isOnline => _online;
  Stream<bool> get onStatusChanged => _controller.stream;

  static const offlineMessage =
      'لا يوجد اتصال بالإنترنت حالياً. يمكنك متابعة التعلّم والمحتوى المحفوظ على جهازك، وأعد المحاولة عند عودة الشبكة.';

  static const offlineShortMessage = 'انقطع الاتصال بالإنترنت';

  static const backOnlineMessage = 'عادت الشبكة. يمكنك المزامنة والمراسلة الآن.';

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await refresh();
    _subscription = _connectivity.onConnectivityChanged.listen(_updateFrom);
  }

  Future<bool> refresh() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _updateFrom(results);
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('Connectivity check failed: $error\n$stack');
      }
      // Fail closed: treat unknown connectivity as offline.
      _setOnline(false);
    }
    return _online;
  }

  void _updateFrom(List<ConnectivityResult> results) {
    final online = results.any((result) => result != ConnectivityResult.none);
    _setOnline(online);
  }

  void _setOnline(bool value) {
    if (_online == value) return;
    _online = value;
    if (!_controller.isClosed) {
      _controller.add(_online);
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _controller.close();
  }
}
