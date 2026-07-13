import 'package:dio/dio.dart';
import 'package:zimstay_finder/core/config/env_config.dart';

class SubscriptionPlanInfo {
  const SubscriptionPlanInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.maxListings,
    required this.analyticsAccess,
    required this.prioritySupport,
    required this.priceCentsMonthly,
  });

  final String id;
  final String name;
  final String description;
  final int maxListings;
  final bool analyticsAccess;
  final bool prioritySupport;
  final int priceCentsMonthly;

  double get priceUsdMonthly => priceCentsMonthly / 100;
  bool get isFree => id == 'free' || priceCentsMonthly <= 0;

  factory SubscriptionPlanInfo.fromJson(Map<String, dynamic> json) =>
      SubscriptionPlanInfo(
        id: json['id'].toString(),
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        maxListings: (json['maxListings'] as num?)?.toInt() ?? 0,
        analyticsAccess: json['analyticsAccess'] == true,
        prioritySupport: json['prioritySupport'] == true,
        priceCentsMonthly: (json['priceCentsMonthly'] as num?)?.toInt() ?? 0,
      );
}

class SubscriptionStatus {
  const SubscriptionStatus({
    required this.planId,
    required this.status,
    required this.listingCount,
    required this.maxListings,
    required this.canCreateListing,
    required this.plan,
    this.currentPeriodEnd,
  });

  final String planId;
  final String status;
  final int listingCount;
  final int maxListings;
  final bool canCreateListing;
  final SubscriptionPlanInfo plan;
  final DateTime? currentPeriodEnd;

  factory SubscriptionStatus.fromJson(Map<String, dynamic> json) {
    final planJson = Map<String, dynamic>.from(json['plan'] as Map? ?? {});
    final usage = Map<String, dynamic>.from(json['usage'] as Map? ?? {});
    final sub = Map<String, dynamic>.from(json['subscription'] as Map? ?? {});
    return SubscriptionStatus(
      planId: sub['planId']?.toString() ?? planJson['id']?.toString() ?? 'free',
      status: sub['status']?.toString() ?? 'active',
      listingCount: (usage['listingCount'] as num?)?.toInt() ?? 0,
      maxListings: (usage['maxListings'] as num?)?.toInt() ?? 5,
      canCreateListing: usage['canCreateListing'] != false,
      plan: SubscriptionPlanInfo.fromJson(planJson),
      currentPeriodEnd: sub['currentPeriodEnd'] != null
          ? DateTime.tryParse(sub['currentPeriodEnd'].toString())
          : null,
    );
  }
}

class SubscriptionCheckoutResult {
  const SubscriptionCheckoutResult({
    required this.mode,
    this.checkoutUrl,
    this.sessionId,
    this.message,
  });

  final String mode;
  final String? checkoutUrl;
  final String? sessionId;
  final String? message;

  bool get isDevBypass => mode == 'dev_bypass';
}

class PlanLimitException implements Exception {
  PlanLimitException(this.message, {this.planId, this.maxListings});
  final String message;
  final String? planId;
  final int? maxListings;

  @override
  String toString() => message;
}

class SubscriptionsApiService {
  SubscriptionsApiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 30),
              ),
            );

  final Dio _dio;

  String get _base {
    var url = EnvConfig.restApiUrl;
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    return url;
  }

  Map<String, String> _headers({String? ownerToken}) {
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

  Future<List<SubscriptionPlanInfo>> fetchPlans() async {
    final res = await _dio.get(
      '$_base/subscriptions/plans',
      options: Options(headers: _headers()),
    );
    return (res.data['data'] as List<dynamic>? ?? [])
        .map((e) => SubscriptionPlanInfo.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SubscriptionStatus> fetchMySubscription({
    required String userId,
    String? ownerToken,
  }) async {
    final res = await _dio.get(
      '$_base/subscriptions/me',
      queryParameters: {'userId': userId},
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    return SubscriptionStatus.fromJson(
      Map<String, dynamic>.from(res.data as Map),
    );
  }

  Future<SubscriptionCheckoutResult> startCheckout({
    required String planId,
    required String userId,
    String? ownerToken,
  }) async {
    final res = await _dio.post(
      '$_base/subscriptions/checkout',
      data: {'planId': planId, 'userId': userId},
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    final data = res.data as Map<String, dynamic>;
    return SubscriptionCheckoutResult(
      mode: data['mode'] as String? ?? 'stripe',
      checkoutUrl: data['checkoutUrl'] as String?,
      sessionId: data['sessionId'] as String?,
      message: data['message'] as String?,
    );
  }

  Future<void> cancel({required String userId, String? ownerToken}) async {
    await _dio.post(
      '$_base/subscriptions/cancel',
      data: {'userId': userId},
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
  }
}
