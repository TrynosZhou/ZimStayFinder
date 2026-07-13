import 'package:dio/dio.dart';
import 'package:zimstay_finder/core/config/env_config.dart';

class DealTransactionModel {
  const DealTransactionModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.ownerId,
    required this.amount,
    required this.commissionAmount,
    required this.commissionPercent,
    required this.status,
    required this.dealType,
    required this.currency,
    this.tenantId,
    this.paymentReference,
    this.notes = '',
    this.createdAt,
    this.completedAt,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String ownerId;
  final String? tenantId;
  final double amount;
  final double commissionAmount;
  final double commissionPercent;
  final String status;
  final String dealType;
  final String currency;
  final String? paymentReference;
  final String notes;
  final DateTime? createdAt;
  final DateTime? completedAt;

  factory DealTransactionModel.fromJson(Map<String, dynamic> json) =>
      DealTransactionModel(
        id: json['id'].toString(),
        listingId: json['listingId'].toString(),
        listingTitle: json['listingTitle'] as String? ?? '',
        ownerId: json['ownerId'].toString(),
        tenantId: json['tenantId']?.toString(),
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        commissionAmount: (json['commissionAmount'] as num?)?.toDouble() ?? 0,
        commissionPercent: (json['commissionPercent'] as num?)?.toDouble() ?? 0,
        status: json['status'] as String? ?? 'pending',
        dealType: json['dealType'] as String? ?? 'rent',
        currency: json['currency'] as String? ?? 'USD',
        paymentReference: json['paymentReference'] as String?,
        notes: json['notes'] as String? ?? '',
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'].toString())
            : null,
        completedAt: json['completedAt'] != null
            ? DateTime.tryParse(json['completedAt'].toString())
            : null,
      );
}

class TransactionsApiService {
  TransactionsApiService({Dio? dio})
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

  Future<double> fetchCommissionRate() async {
    final res = await _dio.get(
      '$_base/transactions/commission-rate',
      options: Options(headers: _headers()),
    );
    return (res.data['commissionPercent'] as num?)?.toDouble() ?? 5;
  }

  Future<List<DealTransactionModel>> fetchMine({
    required String ownerId,
    String? ownerToken,
  }) async {
    final res = await _dio.get(
      '$_base/transactions/me',
      queryParameters: {'ownerId': ownerId},
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    return (res.data['data'] as List<dynamic>? ?? [])
        .map((e) => DealTransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<DealTransactionModel> initiate({
    required String listingId,
    required double amount,
    required String ownerId,
    String? ownerToken,
    String? dealType,
    String? notes,
  }) async {
    final res = await _dio.post(
      '$_base/transactions',
      data: {
        'listingId': listingId,
        'amount': amount,
        'ownerId': ownerId,
        if (dealType != null) 'dealType': dealType,
        if (notes != null) 'notes': notes,
      },
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    return DealTransactionModel.fromJson(
      Map<String, dynamic>.from(res.data as Map),
    );
  }

  Future<DealTransactionModel> complete({
    required String transactionId,
    String? ownerToken,
    String? paymentReference,
  }) async {
    final res = await _dio.post(
      '$_base/transactions/$transactionId/complete',
      data: {
        if (paymentReference != null) 'paymentReference': paymentReference,
      },
      options: Options(headers: _headers(ownerToken: ownerToken)),
    );
    return DealTransactionModel.fromJson(
      Map<String, dynamic>.from(res.data as Map),
    );
  }
}
