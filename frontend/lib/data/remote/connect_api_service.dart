import 'package:dio/dio.dart';
import 'package:zimstay_finder/core/config/env_config.dart';

class ConnectStatus {
  const ConnectStatus({
    required this.configured,
    required this.mode,
    required this.onboarded,
    required this.chargesEnabled,
    required this.payoutsEnabled,
    required this.detailsSubmitted,
    this.accountId,
  });

  final bool configured;
  final String mode;
  final bool onboarded;
  final bool chargesEnabled;
  final bool payoutsEnabled;
  final bool detailsSubmitted;
  final String? accountId;

  factory ConnectStatus.fromJson(Map<String, dynamic> json) => ConnectStatus(
        configured: json['configured'] == true,
        mode: json['mode'] as String? ?? 'dev_bypass',
        onboarded: json['onboarded'] == true,
        chargesEnabled: json['chargesEnabled'] == true,
        payoutsEnabled: json['payoutsEnabled'] == true,
        detailsSubmitted: json['detailsSubmitted'] == true,
        accountId: json['accountId'] as String?,
      );
}

class ConnectOnboardResult {
  const ConnectOnboardResult({
    required this.mode,
    required this.accountId,
    this.onboardingUrl,
    this.status,
  });

  final String mode;
  final String accountId;
  final String? onboardingUrl;
  final ConnectStatus? status;

  bool get isDevBypass => mode == 'dev_bypass';
}

class ConnectApiService {
  ConnectApiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 30),
              ),
            );

  final Dio _dio;

  String get _base {
    var url = EnvConfig.restApiUrl;
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    return url;
  }

  Map<String, String> _headers({String? ownerToken, String? userId}) {
    final headers = <String, String>{
      'apikey': EnvConfig.restApiKey,
      'Authorization': 'Bearer ${EnvConfig.restApiKey}',
      'Content-Type': 'application/json',
    };
    if (ownerToken != null && ownerToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $ownerToken';
    }
    return headers;
  }

  Future<ConnectStatus> fetchStatus({
    required String userId,
    String? ownerToken,
  }) async {
    final res = await _dio.get(
      '$_base/connect/status',
      queryParameters: {'userId': userId},
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    return ConnectStatus.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<ConnectOnboardResult> startOnboarding({
    required String userId,
    String? ownerToken,
  }) async {
    final res = await _dio.post(
      '$_base/connect/onboard',
      data: {'userId': userId},
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    final data = Map<String, dynamic>.from(res.data as Map);
    return ConnectOnboardResult(
      mode: data['mode'] as String? ?? 'stripe',
      accountId: data['accountId'] as String? ?? '',
      onboardingUrl: data['onboardingUrl'] as String?,
      status: data['status'] is Map
          ? ConnectStatus.fromJson(
              Map<String, dynamic>.from(data['status'] as Map),
            )
          : null,
    );
  }

  Future<String> dashboardLink({
    required String userId,
    String? ownerToken,
  }) async {
    final res = await _dio.post(
      '$_base/connect/dashboard-link',
      data: {'userId': userId},
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    return res.data['url'] as String;
  }

  Future<ConnectStatus> disconnect({
    required String userId,
    String? ownerToken,
  }) async {
    final res = await _dio.post(
      '$_base/connect/disconnect',
      data: {'userId': userId},
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    return ConnectStatus.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<({String mode, String? checkoutUrl, String? sessionId})>
      createDealCheckout({
    required String transactionId,
    String? ownerToken,
  }) async {
    final res = await _dio.post(
      '$_base/connect/deal-checkout',
      data: {'transactionId': transactionId},
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    final data = Map<String, dynamic>.from(res.data as Map);
    return (
      mode: data['mode'] as String? ?? 'stripe',
      checkoutUrl: data['checkoutUrl'] as String?,
      sessionId: data['sessionId'] as String?,
    );
  }
}
