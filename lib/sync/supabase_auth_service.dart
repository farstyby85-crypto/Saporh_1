import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/connectivity_service.dart';
import 'supabase_config.dart';
import 'supabase_sync_service.dart';

/// Manages Supabase Auth sessions so every REST/Realtime call carries a JWT.
///
/// Without a session the client is treated as `anon` and RLS write policies
/// keyed on `auth.uid()` reject mutations.
class SupabaseAuthService {
  SupabaseAuthService({required SupabaseSyncService syncService})
      : _syncService = syncService;

  final SupabaseSyncService _syncService;

  bool get isConfigured => SupabaseConfig.isConfigured;

  bool get isSignedIn => currentSession != null;

  Session? get currentSession {
    if (!_syncService.isReady) return null;
    return Supabase.instance.client.auth.currentSession;
  }

  User? get currentUser => currentSession?.user;

  String? get accessToken => currentSession?.accessToken;

  Stream<AuthState> get authStateChanges {
    if (!_syncService.isReady) {
      return const Stream<AuthState>.empty();
    }
    return Supabase.instance.client.auth.onAuthStateChange;
  }

  Future<AuthActionResult> signUp({
    required String email,
    required String password,
    String? displayName,
    bool Function()? isOnline,
  }) async {
    if (isOnline != null && !isOnline()) {
      return const AuthActionResult(
        success: false,
        message: ConnectivityService.offlineMessage,
      );
    }
    if (!await _syncService.initialize()) {
      return const AuthActionResult(
        success: false,
        message: 'لم يتم إعداد Supabase. أضف المفاتيح في ملف .env.local',
      );
    }

    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          if (displayName != null && displayName.trim().isNotEmpty)
            'full_name': displayName.trim(),
        },
      );

      if (response.session == null) {
        return const AuthActionResult(
          success: true,
          message:
              'تم إنشاء الحساب. إن كان تأكيد البريد مفعّلاً، تحقق من بريدك ثم سجّل الدخول.',
          needsEmailConfirmation: true,
        );
      }

      await _syncService.onAuthenticated();
      return AuthActionResult(
        success: true,
        message: 'تم إنشاء الحساب وتسجيل الدخول',
        userId: response.user?.id,
      );
    } on AuthException catch (error) {
      return AuthActionResult(
        success: false,
        message: _mapAuthError(error.message),
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('signUp failed: $error\n$stack');
      }
      return const AuthActionResult(
        success: false,
        message: 'تعذّر إنشاء الحساب. حاول مرة أخرى.',
      );
    }
  }

  Future<AuthActionResult> signIn({
    required String email,
    required String password,
    bool Function()? isOnline,
  }) async {
    if (isOnline != null && !isOnline()) {
      return const AuthActionResult(
        success: false,
        message: ConnectivityService.offlineMessage,
      );
    }
    if (!await _syncService.initialize()) {
      return const AuthActionResult(
        success: false,
        message: 'لم يتم إعداد Supabase. أضف المفاتيح في ملف .env.local',
      );
    }

    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      await _syncService.onAuthenticated();
      return AuthActionResult(
        success: true,
        message: 'تم تسجيل الدخول بنجاح',
        userId: response.user?.id,
      );
    } on AuthException catch (error) {
      return AuthActionResult(
        success: false,
        message: _mapAuthError(error.message),
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('signIn failed: $error\n$stack');
      }
      return const AuthActionResult(
        success: false,
        message: 'تعذّر تسجيل الدخول. حاول مرة أخرى.',
      );
    }
  }

  Future<AuthActionResult> signOut() async {
    if (!_syncService.isReady) {
      return const AuthActionResult(success: true, message: 'تم تسجيل الخروج');
    }

    try {
      await _syncService.stopRealtime();
      await Supabase.instance.client.auth.signOut();
      return const AuthActionResult(
        success: true,
        message: 'تم تسجيل الخروج',
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('signOut failed: $error\n$stack');
      }
      return const AuthActionResult(
        success: false,
        message: 'تعذّر تسجيل الخروج.',
      );
    }
  }

  String _mapAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login') || lower.contains('invalid credentials')) {
      return 'البريد أو كلمة المرور غير صحيحة';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already been registered')) {
      return 'هذا البريد مسجّل مسبقاً. جرّب تسجيل الدخول.';
    }
    if (lower.contains('password')) {
      return 'كلمة المرور ضعيفة أو غير مقبولة (8 أحرف على الأقل مع حرف ورقم)';
    }
    if (lower.contains('email')) {
      return 'تحقق من صحة البريد الإلكتروني';
    }
    return 'تعذر إتمام المصادقة. تحقق من البيانات أو حاول لاحقاً.';
  }
}

class AuthActionResult {
  const AuthActionResult({
    required this.success,
    required this.message,
    this.userId,
    this.needsEmailConfirmation = false,
  });

  final bool success;
  final String message;
  final String? userId;
  final bool needsEmailConfirmation;
}
