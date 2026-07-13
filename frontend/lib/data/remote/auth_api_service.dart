import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zimstay_finder/core/config/env_config.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/domain/models/user_model.dart';

class AuthApiService {
  AuthApiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                sendTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
              ),
            );

  final Dio _dio;

  String get _baseUrl {
    var url = EnvConfig.restApiUrl;
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    return url;
  }

  Map<String, String> get _headers => {
        'apikey': EnvConfig.restApiKey,
        'Authorization': 'Bearer ${EnvConfig.restApiKey}',
        'Content-Type': 'application/json',
      };

  Future<UserModel> login({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    return _authRequest(
      path: '/auth/login',
      body: {
        'email': email.trim().toLowerCase(),
        'password': password,
        'role': expectedRole.name,
      },
    );
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String location,
    required UserRole role,
  }) async {
    return _authRequest(
      path: '/auth/register',
      body: {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'phone': phone.trim(),
        'location': location.trim(),
        'role': role.name,
      },
    );
  }

  /// Validates the session token against PostgreSQL and returns the live user.
  Future<UserModel> fetchMe(String token) async {
    if (!EnvConfig.hasRestApi) {
      throw Exception('PostgreSQL API URL not configured');
    }

    try {
      final response = await _dio.get(
        '$_baseUrl/auth/me',
        options: Options(
          headers: {
            'apikey': EnvConfig.restApiKey,
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );
      final data = response.data as Map<String, dynamic>;
      final userJson = data['user'] as Map<String, dynamic>;
      final refreshed = data['token'] as String? ?? token;
      return UserModel.fromJson(userJson).copyWith(token: refreshed);
    } on DioException catch (e) {
      throw Exception(_extractError(e));
    }
  }

  /// Updates name / phone / location for the signed-in account.
  Future<UserModel> updateProfile({
    required String token,
    String? name,
    String? phone,
    String? location,
  }) async {
    if (!EnvConfig.hasRestApi) {
      throw Exception('PostgreSQL API URL not configured');
    }

    try {
      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (phone != null) body['phone'] = phone;
      if (location != null) body['location'] = location;

      final response = await _dio.patch(
        '$_baseUrl/auth/me',
        data: body,
        options: Options(
          headers: {
            'apikey': EnvConfig.restApiKey,
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );
      final data = response.data as Map<String, dynamic>;
      final userJson = data['user'] as Map<String, dynamic>;
      return UserModel.fromJson(userJson).copyWith(token: token);
    } on DioException catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<UserModel> _authRequest({
    required String path,
    required Map<String, dynamic> body,
  }) async {
    if (!EnvConfig.hasRestApi) {
      throw Exception(
        'PostgreSQL API URL not configured. Set REST_API_URL in .env',
      );
    }

    try {
      final response = await _dio.post(
        '$_baseUrl$path',
        data: body,
        options: Options(headers: _headers),
      );
      final data = response.data as Map<String, dynamic>;
      final userJson = data['user'] as Map<String, dynamic>;
      final token = data['token'] as String? ?? '';
      return UserModel.fromJson(userJson).copyWith(token: token);
    } on DioException catch (e) {
      final message = _extractError(e);
      throw Exception(message);
    }
  }

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] != null) {
      return data['error'].toString();
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return 'Cannot reach the server at ${EnvConfig.restApiUrl}. '
          'Make sure the server is running (cd server && npm run dev) and this device can reach that address.';
    }
    return e.message ?? 'Authentication request failed';
  }
}

final authApiServiceProvider = Provider<AuthApiService>(
  (ref) => AuthApiService(),
);
