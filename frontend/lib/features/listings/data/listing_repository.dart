import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:zimstay_finder/core/config/providers.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/data/local/local_database.dart';
import 'package:zimstay_finder/data/remote/chat_simulator.dart';
import 'package:zimstay_finder/data/remote/gemini_service.dart';
import 'package:zimstay_finder/data/remote/rest_sync_service.dart';
import 'package:zimstay_finder/data/remote/subscriptions_api_service.dart';
import 'package:zimstay_finder/domain/models/chat_message_model.dart';
import 'package:zimstay_finder/domain/models/inquiry_model.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/domain/models/property_notification_model.dart';
import 'package:zimstay_finder/domain/models/review_model.dart';
import 'package:zimstay_finder/domain/models/saved_filter_model.dart';
import 'package:zimstay_finder/domain/models/search_filter.dart';

class ListingRepository {
  ListingRepository(this._db, this._sync);

  final LocalDatabase _db;
  final RestSyncService _sync;
  final _uuid = const Uuid();

  Future<List<ListingModel>> getListings({SearchFilter? filter}) async {
    var listings = await _db.getAllListings();
    if (filter != null) {
      listings = listings.where(filter.matches).toList();
    }
    listings.sort((a, b) {
      final aFeat = a.isActivelyFeatured ? 1 : 0;
      final bFeat = b.isActivelyFeatured ? 1 : 0;
      if (aFeat != bFeat) return bFeat.compareTo(aFeat);
      return b.timestamp.compareTo(a.timestamp);
    });
    return listings;
  }

  Future<void> updateListingLocalOnly(ListingModel listing) async {
    await _db.upsertListing(listing);
  }

  Future<ListingModel?> getListing(String id) => _db.getListingById(id);

  Future<List<ReviewModel>> getReviews(String listingId) =>
      _db.getReviewsForListing(listingId);

  Future<void> addListing(ListingModel listing) async {
    try {
      await _sync.pushListing(listing, isUpdate: false);
      await _db.upsertListing(listing);
      await _checkSavedFilterMatches(listing);
    } on DioException catch (e) {
      final data = e.response?.data;
      if (e.response?.statusCode == 403 &&
          data is Map &&
          data['code'] == 'PLAN_LIMIT') {
        throw PlanLimitException(
          data['error']?.toString() ??
              'Listing limit reached. Upgrade your plan.',
          planId: data['planId']?.toString(),
          maxListings: (data['maxListings'] as num?)?.toInt(),
        );
      }
      rethrow;
    }
  }

  Future<void> updateListing(ListingModel listing) async {
    final previous = await _db.getListingById(listing.id);
    // Stamp the edit so other devices prefer this version after sync.
    final stamped = listing.copyWith(timestamp: DateTime.now());
    await _db.upsertListing(stamped);
    await _sync.pushListing(stamped, isUpdate: true);
    if (previous != null) {
      await _evictRemovedPhotos(previous.imageUrls, stamped.imageUrls);
    }
  }

  Future<void> deleteListing(String id) async {
    final previous = await _db.getListingById(id);
    await _db.deleteListing(id);
    await _sync.deleteListingRemote(id);
    if (previous != null) {
      await _evictRemovedPhotos(previous.imageUrls, const []);
    }
  }

  Future<void> _evictRemovedPhotos(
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

  Future<void> toggleAvailability(String id) async {
    final listing = await _db.getListingById(id);
    if (listing == null) return;
    await updateListing(listing.copyWith(isAvailable: !listing.isAvailable));
  }

  Future<void> toggleFavorite(String tenantId, String listingId) =>
      _db.toggleFavorite(tenantId, listingId);

  Future<bool> isFavorite(String tenantId, String listingId) =>
      _db.isFavorite(tenantId, listingId);

  Future<List<ListingModel>> getFavorites(String tenantId) async {
    final ids = await _db.getFavoriteIds(tenantId);
    final all = await _db.getAllListings();
    return all.where((l) => ids.contains(l.id)).toList();
  }

  Future<void> saveFilter(SavedFilterModel filter) =>
      _db.upsertSavedFilter(filter);

  Future<List<SavedFilterModel>> getSavedFilters(String tenantId) =>
      _db.getSavedFilters(tenantId);

  Future<void> submitInquiry(InquiryModel inquiry) async {
    await _db.insertInquiry(inquiry);

    // Enquiries are also stored as chat messages so Profile → Chats and the
    // listing chat sheet show what the tenant sent.
    final chatMessage = ChatMessageModel(
      id: inquiry.id,
      listingId: inquiry.listingId,
      senderId: inquiry.tenantId,
      senderName: inquiry.agentName,
      message: inquiry.message,
      timestamp: inquiry.timestamp,
      isFromOwner: false,
    );
    await _db.insertChatMessage(chatMessage);

    final listing = await _db.getListingById(inquiry.listingId);
    if (listing != null) {
      await _db.insertNotification(
        PropertyNotificationModel(
          id: _uuid.v4(),
          tenantId: listing.ownerId,
          title: 'New inquiry',
          message:
              '${inquiry.agentName} inquired about ${inquiry.listingTitle}',
          propertyId: inquiry.listingId,
          timestamp: DateTime.now(),
        ),
      );
    }

    await _sync.pushInquiry(inquiry);
    await _sync.pushChatMessage(chatMessage);
  }

  Future<List<InquiryModel>> getTenantInquiries(
    String tenantId, {
    String? email,
    String? name,
  }) async {
    final items = await _db.getInquiriesForTenant(
      tenantId,
      email: email,
      name: name,
    );
    // Re-attach inquiries to the current account if they were saved under an
    // older user id but the same email/name (common after re-register).
    for (final inquiry in items) {
      if (inquiry.tenantId == tenantId) continue;
      final emailMatch = email != null &&
          email.trim().isNotEmpty &&
          inquiry.agentEmail.trim().toLowerCase() == email.trim().toLowerCase();
      final nameMatch = name != null &&
          name.trim().isNotEmpty &&
          inquiry.agentName.trim().toLowerCase() == name.trim().toLowerCase();
      if (!emailMatch && !nameMatch) continue;

      final fixed = InquiryModel(
        id: inquiry.id,
        tenantId: tenantId,
        listingId: inquiry.listingId,
        listingTitle: inquiry.listingTitle,
        agentName: inquiry.agentName,
        agentEmail: inquiry.agentEmail,
        message: inquiry.message,
        timestamp: inquiry.timestamp,
      );
      await _db.insertInquiry(fixed);
      await _db.insertChatMessage(
        ChatMessageModel(
          id: fixed.id,
          listingId: fixed.listingId,
          senderId: tenantId,
          senderName: fixed.agentName,
          message: fixed.message,
          timestamp: fixed.timestamp,
          isFromOwner: false,
        ),
      );
    }
    return _db.getInquiriesForTenant(tenantId, email: email, name: name);
  }

  Future<List<InquiryModel>> getOwnerInquiries(String ownerId) =>
      _db.getInquiriesForOwner(ownerId);

  Future<void> sendChatMessage(ChatMessageModel message) async {
    await _db.insertChatMessage(message);
    await _sync.pushChatMessage(message);
    if (!message.isFromOwner) {
      final listing = await _db.getListingById(message.listingId);
      if (listing != null) {
        final reply = await ChatSimulator.generateReply(
          listing: listing,
          tenantMessage: message.message,
          gemini: GeminiService(),
        );
        if (reply != null) {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          await _db.insertChatMessage(reply);
          await _sync.pushChatMessage(reply);
        }
      }
    }
  }

  /// Messages for a listing, including past enquiries backfilled into chat.
  Future<List<ChatMessageModel>> getChatMessages(String listingId) async {
    final messages = await _db.getChatMessages(listingId);
    final knownIds = messages.map((m) => m.id).toSet();
    final inquiries = await _db.getInquiriesForListing(listingId);

    for (final inquiry in inquiries) {
      if (knownIds.contains(inquiry.id)) continue;
      final fromInquiry = ChatMessageModel(
        id: inquiry.id,
        listingId: inquiry.listingId,
        senderId: inquiry.tenantId,
        senderName: inquiry.agentName,
        message: inquiry.message,
        timestamp: inquiry.timestamp,
        isFromOwner: false,
      );
      await _db.insertChatMessage(fromInquiry);
      messages.add(fromInquiry);
      knownIds.add(inquiry.id);
    }

    messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return messages;
  }

  /// Listings the user has chat/enquiry activity on, newest last message first.
  Future<List<({ListingModel listing, ChatMessageModel lastMessage})>>
      getChatThreads(String userId, {String? email, String? name}) async {
    // Ensure past enquiries exist as chat rows before building threads.
    await getTenantInquiries(userId, email: email, name: name);

    final listings = await _db.getAllListings();
    final byId = {for (final l in listings) l.id: l};
    final tenantInquiryListingIds = {
      for (final inq in await _db.getInquiriesForTenant(
        userId,
        email: email,
        name: name,
      ))
        inq.listingId,
    };
    final threadListingIds = <String>{
      ...await _db.getListingIdsWithChatMessages(),
      ...tenantInquiryListingIds,
      for (final inq in await _db.getInquiriesForOwner(userId)) inq.listingId,
    };

    final threads =
        <({ListingModel listing, ChatMessageModel lastMessage})>[];
    for (final listingId in threadListingIds) {
      final listing = byId[listingId];
      if (listing == null) continue;
      final messages = await getChatMessages(listingId);
      if (messages.isEmpty) continue;

      final isOwner = listing.ownerId == userId;
      final sentMessage = messages.any((m) => m.senderId == userId);
      final hasInquiry = tenantInquiryListingIds.contains(listingId);
      if (!(isOwner || sentMessage || hasInquiry)) continue;

      threads.add((listing: listing, lastMessage: messages.last));
    }

    threads.sort(
      (a, b) => b.lastMessage.timestamp.compareTo(a.lastMessage.timestamp),
    );
    return threads;
  }

  Future<List<PropertyNotificationModel>> getNotifications(String userId) =>
      _db.getNotifications(userId);

  Future<void> markNotificationRead(String id) =>
      _db.markNotificationRead(id);

  Future<void> addRecentSearch(String query) => _db.addRecentSearch(query);

  Future<List<String>> getRecentSearches() => _db.getRecentSearches();

  Future<void> syncFromRemote() async {
    await _sync.pullAll();
  }

  Future<void> _checkSavedFilterMatches(ListingModel listing) async {
    final filters = await _db.getAllSavedFilters();
    final notifiedIds = <String>{};

    for (final filter in filters) {
      final sf = SearchFilter(
        town: filter.town,
        country: filter.country,
        maxPrice: filter.maxPrice,
      );
      if (sf.matches(listing) && !notifiedIds.contains(filter.tenantId)) {
        notifiedIds.add(filter.tenantId);
        await _db.insertNotification(
          PropertyNotificationModel(
            id: _uuid.v4(),
            tenantId: filter.tenantId,
            title: 'New property match',
            message: '${listing.title} in ${listing.town} — \$${listing.price}',
            propertyId: listing.id,
            timestamp: DateTime.now(),
          ),
        );
      }
    }
  }
}

final listingRepositoryProvider = Provider<ListingRepository>(
  (ref) => ListingRepository(
    LocalDatabase.instance,
    RestSyncService(),
  ),
);

/// Bump to force Profile Inquiries / Chats tabs to reload.
final profileInboxTickProvider = StateProvider<int>((ref) => 0);

void refreshProfileInbox(WidgetRef ref) {
  ref.read(profileInboxTickProvider.notifier).state++;
}

final profileInquiriesProvider =
    FutureProvider.autoDispose.family<List<InquiryModel>, String>(
  (ref, key) async {
    ref.watch(profileInboxTickProvider);
    final parts = key.split('|');
    final userId = parts[0];
    final isOwner = parts.length > 1 && parts[1] == 'owner';
    final email = parts.length > 2 ? parts[2] : null;
    final name = parts.length > 3 ? parts.sublist(3).join('|') : null;
    final repo = ref.watch(listingRepositoryProvider);
    try {
      await repo.syncFromRemote();
    } catch (_) {}
    if (isOwner) return repo.getOwnerInquiries(userId);
    return repo.getTenantInquiries(userId, email: email, name: name);
  },
);

typedef ChatThread = ({ListingModel listing, ChatMessageModel lastMessage});

final profileChatThreadsProvider =
    FutureProvider.autoDispose.family<List<ChatThread>, String>(
  (ref, key) async {
    ref.watch(profileInboxTickProvider);
    final parts = key.split('|');
    final userId = parts[0];
    final email = parts.length > 1 ? parts[1] : null;
    final name = parts.length > 2 ? parts.sublist(2).join('|') : null;
    final repo = ref.watch(listingRepositoryProvider);
    try {
      await repo.syncFromRemote();
    } catch (_) {}
    return repo.getChatThreads(userId, email: email, name: name);
  },
);

final listingsProvider =
    FutureProvider.family<List<ListingModel>, SearchFilter>(
  (ref, filter) async {
    final repo = ref.watch(listingRepositoryProvider);
    return repo.getListings(filter: filter);
  },
);

final searchFilterProvider = StateProvider<SearchFilter>(
  (ref) => const SearchFilter(),
);

final syncStatusProvider = StateProvider<SyncStatus>(
  (ref) => SyncStatus.idle,
);

final currencyProvider = StateProvider<String>(
  (ref) => AppConstants.defaultCurrency,
);

final zwgRateProvider = FutureProvider<double>((ref) async {
  final gemini = ref.watch(geminiServiceProvider);
  return gemini.fetchCurrentZwgExchangeRate();
});