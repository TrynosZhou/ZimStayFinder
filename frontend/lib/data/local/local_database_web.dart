import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/data/local/demo_seed_data.dart';
import 'package:zimstay_finder/domain/models/chat_message_model.dart';
import 'package:zimstay_finder/domain/models/inquiry_model.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/domain/models/property_notification_model.dart';
import 'package:zimstay_finder/domain/models/review_model.dart';
import 'package:zimstay_finder/domain/models/saved_filter_model.dart';
import 'package:zimstay_finder/domain/models/user_model.dart';

/// Web/localStorage-backed database (shared_preferences JSON blob).
class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  static const _storageKey = 'zimstay_web_db';
  Map<String, dynamic>? _cache;
  bool _seeded = false;

  /// Compatibility shim — mobile uses sqflite Database; web uses JSON store.
  Future<void> get database async => _store();

  Future<Map<String, dynamic>> _store() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    _cache = raw != null
        ? jsonDecode(raw) as Map<String, dynamic>
        : <String, dynamic>{
            'users': <Map<String, dynamic>>[],
            'listings': <Map<String, dynamic>>[],
            'favorites': <Map<String, dynamic>>[],
            'reviews': <Map<String, dynamic>>[],
            'saved_filters': <Map<String, dynamic>>[],
            'notifications': <Map<String, dynamic>>[],
            'inquiries': <Map<String, dynamic>>[],
            'chat_messages': <Map<String, dynamic>>[],
            'recent_searches': <Map<String, dynamic>>[],
          };
    if (!_seeded) {
      await _seedIfEmpty();
      _seeded = true;
    }
    return _cache!;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_cache));
  }

  List<Map<String, dynamic>> _table(String name) =>
      (_cache![name] as List<dynamic>).cast<Map<String, dynamic>>();

  Future<void> _seedIfEmpty() async {
    await ensureDemoListings(force: false);
  }

  /// Public entry used by the UI to guarantee demo town listings exist.
  Future<void> ensureDemoListings({bool force = true}) async {
    await _store();
    for (final l in DemoSeedData.listings) {
      final idx = _table('listings').indexWhere((row) => row['id'] == l.id);
      if (idx >= 0) {
        if (force) _table('listings')[idx] = l.toJson();
      } else {
        _table('listings').add(l.toJson());
      }
    }
    for (final r in DemoSeedData.reviews) {
      final idx = _table('reviews').indexWhere((row) => row['id'] == r.id);
      if (idx >= 0) {
        if (force) _table('reviews')[idx] = r.toJson();
      } else {
        _table('reviews').add(r.toJson());
      }
    }
    await _persist();
  }

  // --- Users ---
  Future<void> upsertUser(UserModel user, {Object? db}) async {
    await _store();
    final users = _table('users');
    users.removeWhere((u) => u['id'] == user.id);
    users.add(user.toJson());
    await _persist();
  }

  Future<UserModel?> getUserByEmail(String email) async {
    await _store();
    final row = _table('users').cast<Map<String, dynamic>?>().firstWhere(
          (u) => u!['email'] == email,
          orElse: () => null,
        );
    return row != null ? UserModel.fromJson(row) : null;
  }

  Future<UserModel?> getUserById(String id) async {
    await _store();
    final row = _table('users').cast<Map<String, dynamic>?>().firstWhere(
          (u) => u!['id'] == id,
          orElse: () => null,
        );
    return row != null ? UserModel.fromJson(row) : null;
  }

  Future<UserModel?> getSessionUser() async {
    await _store();
    for (final u in _table('users')) {
      final token = u['token'] as String? ?? '';
      if (token.isNotEmpty) return UserModel.fromJson(u);
    }
    return null;
  }

  Future<void> clearSession() async {
    await _store();
    for (final u in _table('users')) {
      u['token'] = '';
    }
    await _persist();
  }

  Future<void> clearLocalUsers() async {
    await _store();
    _table('users').clear();
    await _persist();
  }

  // --- Listings ---
  Future<void> upsertListing(ListingModel listing, {Object? db}) async {
    await _store();
    final listings = _table('listings');
    listings.removeWhere((l) => l['id'] == listing.id);
    listings.add(listing.toJson());
    await _persist();
  }

  Future<List<ListingModel>> getAllListings() async {
    await _store();
    return _table('listings')
        .map((r) => ListingModel.fromJson(r))
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  Future<ListingModel?> getListingById(String id) async {
    await _store();
    final row = _table('listings').cast<Map<String, dynamic>?>().firstWhere(
          (l) => l!['id'] == id,
          orElse: () => null,
        );
    return row != null ? ListingModel.fromJson(row) : null;
  }

  Future<void> deleteListing(String id) async {
    await _store();
    _table('listings').removeWhere((l) => l['id'] == id);
    await _persist();
  }

  Future<void> replaceAllListings(List<ListingModel> listings) async {
    await _store();
    _table('listings')
      ..clear()
      ..addAll(listings.map((l) => l.toJson()));
    await _persist();
  }

  // --- Favorites ---
  Future<void> toggleFavorite(String tenantId, String listingId) async {
    await _store();
    final favs = _table('favorites');
    final idx = favs.indexWhere(
      (f) => f['tenantId'] == tenantId && f['listingId'] == listingId,
    );
    if (idx >= 0) {
      favs.removeAt(idx);
    } else {
      favs.add({'tenantId': tenantId, 'listingId': listingId});
    }
    await _persist();
  }

  Future<bool> isFavorite(String tenantId, String listingId) async {
    await _store();
    return _table('favorites').any(
      (f) => f['tenantId'] == tenantId && f['listingId'] == listingId,
    );
  }

  Future<List<String>> getFavoriteIds(String tenantId) async {
    await _store();
    return _table('favorites')
        .where((f) => f['tenantId'] == tenantId)
        .map((f) => f['listingId'] as String)
        .toList();
  }

  // --- Reviews ---
  Future<void> upsertReview(ReviewModel review, {Object? db}) async {
    await _store();
    final reviews = _table('reviews');
    reviews.removeWhere((r) => r['id'] == review.id);
    reviews.add(review.toJson());
    await _persist();
  }

  Future<List<ReviewModel>> getReviewsForListing(String listingId) async {
    await _store();
    return _table('reviews')
        .where((r) => r['listingId'] == listingId)
        .map((r) => ReviewModel.fromJson(r))
        .toList();
  }

  // --- Saved filters ---
  Future<void> upsertSavedFilter(SavedFilterModel filter) async {
    await _store();
    final filters = _table('saved_filters');
    filters.removeWhere((f) => f['id'] == filter.id);
    filters.add(filter.toJson());
    await _persist();
  }

  Future<List<SavedFilterModel>> getAllSavedFilters() async {
    await _store();
    return _table('saved_filters')
        .map((r) => SavedFilterModel.fromJson(r))
        .toList();
  }

  Future<List<SavedFilterModel>> getSavedFilters(String tenantId) async {
    await _store();
    return _table('saved_filters')
        .where((f) => f['tenantId'] == tenantId)
        .map((r) => SavedFilterModel.fromJson(r))
        .toList();
  }

  // --- Notifications ---
  Future<void> insertNotification(PropertyNotificationModel n) async {
    await _store();
    _table('notifications').add(n.toJson());
    await _persist();
  }

  Future<List<PropertyNotificationModel>> getNotifications(
    String tenantId,
  ) async {
    await _store();
    return _table('notifications')
        .where((n) => n['tenantId'] == tenantId)
        .map((r) => PropertyNotificationModel.fromJson(r))
        .toList();
  }

  Future<void> markNotificationRead(String id) async {
    await _store();
    for (final n in _table('notifications')) {
      if (n['id'] == id) n['isRead'] = true;
    }
    await _persist();
  }

  // --- Inquiries ---
  Future<void> insertInquiry(InquiryModel inquiry) async {
    await _store();
    final table = _table('inquiries');
    table.removeWhere((i) => i['id'] == inquiry.id);
    table.add(inquiry.toJson());
    await _persist();
  }

  Future<List<InquiryModel>> getInquiriesForTenant(
    String tenantId, {
    String? email,
    String? name,
  }) async {
    await _store();
    final emailNeedle = email?.trim().toLowerCase() ?? '';
    final nameNeedle = name?.trim().toLowerCase() ?? '';
    return _table('inquiries')
        .where((i) {
          if (i['tenantId'] == tenantId) return true;
          if (emailNeedle.isNotEmpty &&
              (i['agentEmail'] as String? ?? '').toLowerCase() == emailNeedle) {
            return true;
          }
          if (nameNeedle.isNotEmpty &&
              (i['agentName'] as String? ?? '').toLowerCase() == nameNeedle) {
            return true;
          }
          return false;
        })
        .map((r) => InquiryModel.fromJson(r))
        .toList();
  }

  Future<List<InquiryModel>> getInquiriesForOwner(String ownerId) async {
    await _store();
    final listingIds = _table('listings')
        .where((l) => l['ownerId'] == ownerId)
        .map((l) => l['id'] as String)
        .toSet();
    return _table('inquiries')
        .where((i) => listingIds.contains(i['listingId']))
        .map((r) => InquiryModel.fromJson(r))
        .toList();
  }

  Future<List<InquiryModel>> getInquiriesForListing(String listingId) async {
    await _store();
    final list = _table('inquiries')
        .where((i) => i['listingId'] == listingId)
        .map((r) => InquiryModel.fromJson(r))
        .toList();
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  // --- Chat ---
  Future<void> insertChatMessage(ChatMessageModel msg) async {
    await _store();
    final table = _table('chat_messages');
    table.removeWhere((m) => m['id'] == msg.id);
    table.add(msg.toJson());
    await _persist();
  }

  Future<List<ChatMessageModel>> getChatMessages(String listingId) async {
    await _store();
    final list = _table('chat_messages')
        .where((m) => m['listingId'] == listingId)
        .map((r) => ChatMessageModel.fromJson(r))
        .toList();
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  Future<List<String>> getListingIdsWithChatMessages() async {
    await _store();
    return _table('chat_messages')
        .map((m) => m['listingId'] as String)
        .toSet()
        .toList();
  }

  // --- Recent searches ---
  Future<void> addRecentSearch(String query) async {
    if (query.trim().isEmpty) return;
    await _store();
    _table('recent_searches').insert(0, {
      'query': query.trim(),
      'timestamp': DateTime.now().toIso8601String(),
    });
    if (_table('recent_searches').length > AppConstants.maxRecentSearches) {
      _table('recent_searches').removeRange(
        AppConstants.maxRecentSearches,
        _table('recent_searches').length,
      );
    }
    await _persist();
  }

  Future<List<String>> getRecentSearches() async {
    await _store();
    return _table('recent_searches')
        .map((r) => r['query'] as String)
        .toList();
  }
}
