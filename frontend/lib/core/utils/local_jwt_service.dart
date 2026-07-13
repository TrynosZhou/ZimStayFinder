import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/domain/models/user_model.dart';

/// JWT helpers shared with the PostgreSQL API backend.
class LocalJwtService {
  LocalJwtService._();

  static String createToken(UserModel user) {
    final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})));
    final expiry = DateTime.now()
        .add(const Duration(hours: AppConstants.jwtExpiryHours))
        .millisecondsSinceEpoch;
    final payload = base64Url.encode(utf8.encode(jsonEncode({
      'sub': user.id,
      'email': user.email,
      'role': user.role.name,
      'exp': expiry,
    })));
    final signature = base64Url.encode(
      sha256.convert(utf8.encode('$header.$payload.zimstay_secret')).bytes,
    );
    return '$header.$payload.$signature';
  }

  static bool isValid(String? token) {
    if (token == null || token.isEmpty) return false;
    final parts = token.split('.');
    if (parts.length != 3) return false;
    try {
      final payloadJson = utf8.decode(base64Url.decode(_padBase64(parts[1])));
      final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
      final exp = payload['exp'] as int?;
      if (exp == null) return false;
      return DateTime.now().millisecondsSinceEpoch < exp;
    } catch (_) {
      return false;
    }
  }

  static String _padBase64(String input) {
    final mod = input.length % 4;
    if (mod == 0) return input;
    return input + '=' * (4 - mod);
  }

  static String generatePasswordHash(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  static bool verifyPassword(String password, String hash) {
    return generatePasswordHash(password) == hash;
  }

  static String generateId() {
    return List.generate(16, (_) => Random.secure().nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }
}
