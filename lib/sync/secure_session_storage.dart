import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Persists Supabase auth sessions in platform secure storage
/// (Keychain on iOS, Keystore-backed AES-GCM on Android).
class SecureSessionLocalStorage extends LocalStorage {
  SecureSessionLocalStorage({String? persistSessionKey})
      : persistSessionKey = persistSessionKey ?? 'sabora_supabase_session';

  final String persistSessionKey;

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async {
    final value = await accessToken();
    return value != null && value.isNotEmpty;
  }

  @override
  Future<String?> accessToken() async {
    try {
      return await _storage.read(key: persistSessionKey);
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('SecureSessionLocalStorage.read failed: $error\n$stack');
      }
      return null;
    }
  }

  @override
  Future<void> removePersistedSession() async {
    try {
      await _storage.delete(key: persistSessionKey);
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('SecureSessionLocalStorage.delete failed: $error\n$stack');
      }
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    try {
      await _storage.write(
        key: persistSessionKey,
        value: persistSessionString,
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('SecureSessionLocalStorage.write failed: $error\n$stack');
      }
      rethrow;
    }
  }
}
