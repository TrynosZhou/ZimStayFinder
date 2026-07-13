import 'package:dio/dio.dart';
import 'package:zimstay_finder/core/config/env_config.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';

class FeaturedPackage {
  const FeaturedPackage({
    required this.id,
    required this.days,
    required this.amountCents,
    required this.label,
  });

  final String id;
  final int days;
  final int amountCents;
  final String label;

  double get amountUsd => amountCents / 100;

  factory FeaturedPackage.fromJson(Map<String, dynamic> json) =>
      FeaturedPackage(
        id: json['id'].toString(),
        days: (json['days'] as num).toInt(),
        amountCents: (json['amountCents'] as num).toInt(),
        label: json['label'] as String? ?? '',
      );
}

class FeaturedCheckoutResult {
  const FeaturedCheckoutResult({
    required this.mode,
    this.checkoutUrl,
    this.sessionId,
    this.listing,
    this.message,
  });

  final String mode;
  final String? checkoutUrl;
  final String? sessionId;
  final ListingModel? listing;
  final String? message;

  bool get isDevBypass => mode == 'dev_bypass';
}

class PaymentsApiService {
  PaymentsApiService({Dio? dio})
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

  Map<String, String> get _headers => {
        'apikey': EnvConfig.restApiKey,
        'Authorization': 'Bearer ${EnvConfig.restApiKey}',
        'Content-Type': 'application/json',
      };

  Future<List<FeaturedPackage>> fetchFeaturedPackages() async {
    final res = await _dio.get(
      '$_base/payments/featured-packages',
      options: Options(headers: _headers),
    );
    final list = (res.data['data'] as List<dynamic>? ?? [])
        .map((e) => FeaturedPackage.fromJson(e as Map<String, dynamic>))
        .toList();
    return list;
  }

  Future<FeaturedCheckoutResult> startFeaturedCheckout({
    required String listingId,
    required String packageId,
    String? ownerToken,
  }) async {
    final headers = Map<String, String>.from(_headers);
    if (ownerToken != null && ownerToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $ownerToken';
    }
    final res = await _dio.post(
      '$_base/payments/featured/checkout',
      data: {'listingId': listingId, 'packageId': packageId},
      options: Options(headers: headers),
    );
    final data = res.data as Map<String, dynamic>;
    return FeaturedCheckoutResult(
      mode: data['mode'] as String? ?? 'stripe',
      checkoutUrl: data['checkoutUrl'] as String?,
      sessionId: data['sessionId'] as String?,
      listing: data['listing'] is Map
          ? ListingModel.fromJson(
              Map<String, dynamic>.from(data['listing'] as Map),
            )
          : null,
      message: data['message'] as String?,
    );
  }

  Future<ListingModel?> confirmFeaturedCheckout(String sessionId) async {
    final res = await _dio.post(
      '$_base/payments/featured/confirm',
      data: {'sessionId': sessionId},
      options: Options(headers: _headers),
    );
    final listing = res.data['listing'];
    if (listing is Map) {
      return ListingModel.fromJson(Map<String, dynamic>.from(listing));
    }
    return null;
  }
}
