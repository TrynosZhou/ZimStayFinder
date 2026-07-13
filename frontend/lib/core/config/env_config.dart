import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:zimstay_finder/core/config/api_host.dart';

/// Runtime configuration from .env or --dart-define.
class EnvConfig {
  EnvConfig._();

  static String get geminiApiKey =>
      _value('GEMINI_API_KEY', const String.fromEnvironment('GEMINI_API_KEY'));

  static String get mapsApiKey =>
      _value('MAPS_API_KEY', const String.fromEnvironment('MAPS_API_KEY'));

  static String get restApiUrl =>
      remapLocalhost(_value('REST_API_URL', const String.fromEnvironment('REST_API_URL')));

  static String get restApiKey =>
      _value('REST_API_KEY', const String.fromEnvironment('REST_API_KEY'));

  static bool get hasGeminiKey => geminiApiKey.isNotEmpty;
  static bool get hasMapsKey => mapsApiKey.isNotEmpty;
  static bool get hasRestApi => restApiUrl.isNotEmpty;
  static bool get usesPostgres => hasRestApi;

  static String _value(String envKey, String dartDefine) {
    final fromEnv = dotenv.maybeGet(envKey);
    if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
    if (dartDefine.isNotEmpty) return dartDefine;
    return '';
  }
}
