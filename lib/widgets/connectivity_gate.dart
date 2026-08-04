import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_scope.dart';
import '../services/connectivity_service.dart';
import '../theme/app_colors.dart';

/// Shows a persistent, clear offline banner and snackbars on status changes.
class ConnectivityGate extends StatefulWidget {
  const ConnectivityGate({
    super.key,
    required this.service,
    required this.child,
  });

  final ConnectivityService service;
  final Widget child;

  @override
  State<ConnectivityGate> createState() => _ConnectivityGateState();
}

class _ConnectivityGateState extends State<ConnectivityGate> {
  StreamSubscription<bool>? _subscription;
  bool _online = true;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _online = widget.service.isOnline;
    _subscription = widget.service.onStatusChanged.listen(_onStatus);
    widget.service.start().then((_) {
      if (!mounted) return;
      setState(() {
        _online = widget.service.isOnline;
        _ready = true;
      });
      if (!_online) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showSnack(ConnectivityService.offlineMessage, isError: true);
        });
      }
    });
  }

  void _onStatus(bool online) {
    if (!mounted) return;
    final wasOnline = _online;
    setState(() {
      _online = online;
      _ready = true;
    });

    if (wasOnline && !online) {
      _showSnack(ConnectivityService.offlineMessage, isError: true);
    } else if (!wasOnline && online) {
      _showSnack(ConnectivityService.backOnlineMessage, isError: false);
      _autoSyncOnReconnect();
    }
  }

  Future<void> _autoSyncOnReconnect() async {
    final sync = AppScope.syncRead(context);
    if (!sync.isConfigured) return;
    try {
      await sync.syncNow(isOnline: () => widget.service.isOnline);
    } catch (error, stack) {
      // Soft background sync — never crash the UI on reconnect.
      if (kDebugMode) {
        debugPrint('Auto-sync on reconnect failed: $error\n$stack');
      }
    }
  }

  void _showSnack(String message, {required bool isError}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: isError ? 5 : 3),
          backgroundColor: isError ? AppColors.coral : AppColors.deepTeal,
          content: Row(
            children: [
              Icon(
                isError ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                color: AppColors.white,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        if (_ready && !_online)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Material(
              elevation: 6,
              color: AppColors.danger,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.wifi_off_rounded,
                          color: AppColors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ConnectivityService.offlineMessage,
                          style: GoogleFonts.cairo(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
