import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:zimstay_finder/core/config/env_config.dart';
import 'package:zimstay_finder/data/local/local_database.dart';
import 'package:zimstay_finder/domain/models/chat_message_model.dart';
import 'package:zimstay_finder/domain/models/inquiry_model.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/domain/models/review_model.dart';

class RestSyncService {
  RestSyncService({Dio? dio, LocalDatabase? db})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                sendTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
              ),
            ),
        _db = db ?? LocalDatabase.instance;

  final Dio _dio;
  final LocalDatabase _db;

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

  Future<List<ListingModel>> pullListings() async {
    if (!EnvConfig.hasRestApi) return [];
    try {
      final response = await _dio.get(
        '$_baseUrl/listings',
        options: Options(headers: _headers),
      );
      final data = response.data;
      final List<dynamic> items;
      if (data is List) {
        items = data;
      } else if (data is Map && data['data'] is List) {
        items = data['data'] as List<dynamic>;
      } else {
        return [];
      }
      final listings = items
          .map((e) => ListingModel.fromJson(e as Map<String, dynamic>))
          .toList();
      await _applyRemoteListings(listings);
      return listings;
    } catch (_) {
      return [];
    }
  }

  /// Full sync from TypeORM PostgreSQL backend (/api/sync/pull).
  /// Server is the source of truth: local listings are replaced so removed
  /// photos and deleted properties disappear on every device.
  Future<void> pullAll() async {
    if (!EnvConfig.hasRestApi) return;
    try {
      final response = await _dio.get(
        '$_baseUrl/sync/pull',
        options: Options(headers: _headers),
      );
      final data = response.data as Map<String, dynamic>;

      final listings = (data['listings'] as List<dynamic>? ?? [])
          .map((e) => ListingModel.fromJson(e as Map<String, dynamic>))
          .toList();
      await _applyRemoteListings(listings);

      final reviews = (data['reviews'] as List<dynamic>? ?? [])
          .map((e) => ReviewModel.fromJson(e as Map<String, dynamic>));
      for (final review in reviews) {
        await _db.upsertReview(review);
      }

      final inquiries = (data['inquiries'] as List<dynamic>? ?? [])
          .map((e) => InquiryModel.fromJson(e as Map<String, dynamic>));
      for (final inquiry in inquiries) {
        await _db.insertInquiry(inquiry);
      }

      final chatMessages = (data['chatMessages'] as List<dynamic>? ?? [])
          .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>));
      for (final message in chatMessages) {
        await _db.insertChatMessage(message);
      }
    } catch (_) {
      // Offline-first: keep local data
    }
  }

  Future<void> _applyRemoteListings(List<ListingModel> remote) async {
    final previous = await _db.getAllListings();
    final previousById = {for (final l in previous) l.id: l};

    for (final listing in remote) {
      final old = previousById[listing.id];
      if (old != null) {
        await _evictRemovedImages(old.imageUrls, listing.imageUrls);
      }
    }
    for (final old in previous) {
      if (!remote.any((r) => r.id == old.id)) {
        await _evictRemovedImages(old.imageUrls, const []);
      }
    }

    await _db.replaceAllListings(remote);
  }

  Future<void> _evictRemovedImages(
    List<String> before,
    List<String> after,
  ) async {
    final kept = after.toSet();
    for (final url in before) {
      if (!kept.contains(url) &&
          (url.startsWith('http://') || url.startsWith('https://'))) {
        try {
          await CachedNetworkImage.evictFromCache(url);
        } catch (_) {}
      }
    }
  }

  /// Creates or updates a listing on the server (PUT preferred for edits).
  /// Throws [DioException] with response code 403 / PLAN_LIMIT so the UI can upsell.
  Future<void> pushListing(ListingModel listing, {bool isUpdate = false}) async {
    if (!EnvConfig.hasRestApi) return;
    try {
      if (isUpdate) {
        await _dio.put(
          '$_baseUrl/listings/${listing.id}',
          data: listing.toJson(),
          options: Options(headers: _headers),
        );
      } else {
        await _dio.post(
          '$_baseUrl/listings',
          data: listing.toJson(),
          options: Options(headers: _headers),
        );
      }
    } on DioException catch (e) {
      final code = e.response?.data is Map
          ? (e.response!.data as Map)['code']
          : null;
      if (e.response?.statusCode == 403 && code == 'PLAN_LIMIT') {
        rethrow;
      }
      // Fallback the other way so a first publish still lands if PUT 404s,
      // and an edit still lands if POST conflicts.
      try {
        if (isUpdate) {
          await _dio.post(
            '$_baseUrl/listings',
            data: listing.toJson(),
            options: Options(headers: _headers),
          );
        } else {
          await _dio.put(
            '$_baseUrl/listings/${listing.id}',
            data: listing.toJson(),
            options: Options(headers: _headers),
          );
        }
      } on DioException catch (e2) {
        final code2 = e2.response?.data is Map
            ? (e2.response!.data as Map)['code']
            : null;
        if (e2.response?.statusCode == 403 && code2 == 'PLAN_LIMIT') {
          rethrow;
        }
      } catch (_) {}
    } catch (_) {}
  }

  Future<void> deleteListingRemote(String id) async {
    if (!EnvConfig.hasRestApi) return;
    try {
      await _dio.delete(
        '$_baseUrl/listings/$id',
        options: Options(headers: _headers),
      );
    } catch (_) {}
  }

  Future<void> pushInquiry(InquiryModel inquiry) async {
    if (!EnvConfig.hasRestApi) return;
    try {
      await _dio.post(
        '$_baseUrl/sync/inquiries',
        data: inquiry.toJson(),
        options: Options(headers: _headers),
      );
    } catch (_) {}
  }

  Future<void> pushChatMessage(ChatMessageModel message) async {
    if (!EnvConfig.hasRestApi) return;
    try {
      await _dio.post(
        '$_baseUrl/sync/chat-messages',
        data: message.toJson(),
        options: Options(headers: _headers),
      );
    } catch (_) {}
  }
}
