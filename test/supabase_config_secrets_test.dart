import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabora/sync/supabase_config.dart';

String _jwtWithRole(String role) {
  String b64(Map<String, Object?> map) {
    final bytes = utf8.encode(jsonEncode(map));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  final header = b64({'alg': 'HS256', 'typ': 'JWT'});
  final payload = b64({'role': role, 'iss': 'supabase'});
  return '$header.$payload.sig';
}

void main() {
  group('SupabaseConfig.looksLikeServiceRoleKey', () {
    test('rejects explicit service_role marker', () {
      expect(
        SupabaseConfig.looksLikeServiceRoleKey('service_role_secret'),
        isTrue,
      );
    });

    test('rejects sb_secret_ prefix', () {
      expect(
        SupabaseConfig.looksLikeServiceRoleKey('sb_secret_abc123'),
        isTrue,
      );
    });

    test('rejects JWT with service_role claim', () {
      expect(
        SupabaseConfig.looksLikeServiceRoleKey(_jwtWithRole('service_role')),
        isTrue,
      );
    });

    test('allows publishable key', () {
      expect(
        SupabaseConfig.looksLikeServiceRoleKey(
          SupabaseConfig.productionAnonKey,
        ),
        isFalse,
      );
    });

    test('allows anon JWT', () {
      expect(
        SupabaseConfig.looksLikeServiceRoleKey(_jwtWithRole('anon')),
        isFalse,
      );
    });
  });
}
