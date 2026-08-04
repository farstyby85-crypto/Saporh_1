import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../sync/supabase_config.dart';

/// Monitors network connectivity and verifies real HTTPS reachability.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final _controller = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  // Fail closed until the first real probe completes.
  bool _online = false;
  bool _started = false;

  bool get isOnline => _online;
  Stream<bool> get onStatusChanged => _controller.stream;

  static const offlineMessage =
      'لا يوجد اتصال بالإنترنت حالياً. يمكنك متابعة التعلّم والمحتوى المحفوظ على جهازك، وأعد المحاولة عند عودة الشبكة.';

  static const offlineShortMessage = 'انقطع الاتصال بالإنترنت';

  static const backOnlineMessage = 'عادت الشبكة. يمكنك المزامنة والمراسلة الآن.';

  static const _probeTimeout = Duration(seconds: 3);

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await refresh();
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      // Fire-and-forget probe; UI listens to [_controller].
      unawaited(_applyResults(results));
    });
  }

  Future<bool> refresh() async {
    try {
      final results = await _connectivity.checkConnectivity();
      await _applyResults(results);
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('Connectivity check failed: $error\n$stack');
      }
      // Fail closed: treat unknown connectivity as offline.
      _setOnline(false);
    }
    return _online;
  }

  Future<void> _applyResults(List<ConnectivityResult> results) async {
    final linkUp = results.any((result) => result != ConnectivityResult.none);
    if (!linkUp) {
      _setOnline(false);
      return;
    }
    final reachable = await _hasInternetReachability();
    _setOnline(reachable);
  }

  /// Confirms the device can actually reach the production API over HTTPS.
  Future<bool> _hasInternetReachability() async {
    if (kIsWeb) return true;
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = _probeTimeout;
      final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/');
      final request = await client.headUrl(uri).timeout(_probeTimeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set('apikey', SupabaseConfig.anonKey);
      // Any HTTP response proves the network path to production is live.
      final response = await request.close().timeout(_probeTimeout);
      await response.drain<void>();
      return response.statusCode > 0 && response.statusCode < 600;
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('Reachability probe failed: $error\n$stack');
      }
      return false;
    } finally {
      client?.close(force: true);
    }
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
