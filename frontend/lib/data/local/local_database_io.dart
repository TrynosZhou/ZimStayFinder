import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/data/local/demo_seed_data.dart';
import 'package:zimstay_finder/domain/models/chat_message_model.dart';
import 'package:zimstay_finder/domain/models/inquiry_model.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/domain/models/property_notification_model.dart';
import 'package:zimstay_finder/domain/models/review_model.dart';
import 'package:zimstay_finder/domain/models/saved_filter_model.dart';
import 'package:zimstay_finder/domain/models/user_model.dart';

class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'zimstay_finder.db');
    final db = await openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    await _ensureDemoListings(db);
    return db;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE listings ADD COLUMN panoramaUrl TEXT DEFAULT ""',
      );
    }
    if (oldVersion < 3) {
      await db.execute(
        "ALTER TABLE listings ADD COLUMN listingPurpose TEXT DEFAULT 'rent'",
      );
    }
    if (oldVersion < 4) {
      // Force-refresh demo listings so towns like Masvingo appear.
      await _ensureDemoListings(db, force: true);
    }
    if (oldVersion < 5) {
      await db.execute(
        "ALTER TABLE listings ADD COLUMN status TEXT DEFAULT 'active'",
      );
      await db.execute(
        'ALTER TABLE listings ADD COLUMN isFeatured INTEGER DEFAULT 0',
      );
      await db.execute('ALTER TABLE listings ADD COLUMN featuredUntil TEXT');
      await db.execute(
        'ALTER TABLE listings ADD COLUMN featuredPaymentId TEXT',
      );
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        role TEXT NOT NULL,
        phone TEXT,
        location TEXT,
        token TEXT,
        passwordHash TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE listings (
        id TEXT PRIMARY KEY,
        ownerId TEXT NOT NULL,
        ownerName TEXT,
        title TEXT NOT NULL,
        description TEXT,
        price REAL NOT NULL,
        currency TEXT,
        country TEXT,
        town TEXT,
        streetAddress TEXT,
        amenities TEXT,
        imageUrls TEXT,
        panoramaUrl TEXT,
        listingPurpose TEXT,
        isAvailable INTEGER,
        contactPhone TEXT,
        latitude REAL,
        longitude REAL,
        status TEXT,
        isFeatured INTEGER,
        featuredUntil TEXT,
        featuredPaymentId TEXT,
        timestamp TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE favorites (
        tenantId TEXT NOT NULL,
        listingId TEXT NOT NULL,
        PRIMARY KEY (tenantId, listingId)
      )
    ''');
    await db.execute('''
      CREATE TABLE reviews (
        id TEXT PRIMARY KEY,
        listingId TEXT NOT NULL,
        tenantId TEXT NOT NULL,
        tenantName TEXT,
        rating INTEGER,
        feedback TEXT,
        timestamp TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE saved_filters (
        id TEXT PRIMARY KEY,
        tenantId TEXT NOT NULL,
        name TEXT NOT NULL,
        country TEXT,
        town TEXT,
        maxPrice REAL,
        emailNotificationsEnabled INTEGER,
        pushNotificationsEnabled INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE notifications (
        id TEXT PRIMARY KEY,
        tenantId TEXT NOT NULL,
        title TEXT,
        message TEXT,
        propertyId TEXT,
        isRead INTEGER,
        timestamp TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE inquiries (
        id TEXT PRIMARY KEY,
        tenantId TEXT NOT NULL,
        listingId TEXT NOT NULL,
        listingTitle TEXT,
        agentName TEXT,
        agentEmail TEXT,
        message TEXT,
        timestamp TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE chat_messages (
        id TEXT PRIMARY KEY,
        listingId TEXT NOT NULL,
        senderId TEXT NOT NULL,
        senderName TEXT,
        message TEXT,
        timestamp TEXT,
        isFromOwner INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE recent_searches (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        query TEXT NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');
  }

  Future<void> _ensureDemoListings(Database db, {bool force = false}) async {
    for (final listing in DemoSeedData.listings) {
      if (!force) {
        final existing = await db.query(
          'listings',
          where: 'id = ?',
          whereArgs: [listing.id],
          limit: 1,
        );
        if (existing.isNotEmpty) continue;
      }
      await upsertListing(listing, db: db);
    }
    for (final review in DemoSeedData.reviews) {
      if (!force) {
        final existing = await db.query(
          'reviews',
          where: 'id = ?',
          whereArgs: [review.id],
          limit: 1,
        );
        if (existing.isNotEmpty) continue;
      }
      await upsertReview(review, db: db);
    }
  }

  /// Public entry used by the UI to guarantee demo town listings exist.
  Future<void> ensureDemoListings({bool force = true}) async {
    final db = await database;
    await _ensureDemoListings(db, force: force);
  }

  // --- Users ---
  Future<void> upsertUser(UserModel user, {Database? db}) async {
    final database = db ?? await this.database;
    await database.insert(
      'users',
      {
        'id': user.id,
        'name': user.name,
        'email': user.email,
        'role': user.role.name,
        'phone': user.phone,
        'location': user.location,
        'token': user.token,
        'passwordHash': user.passwordHash,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserModel?> getUserByEmail(String email) async {
    final db = await database;
    final rows = await db.query('users', where: 'email = ?', whereArgs: [email]);
    if (rows.isEmpty) return null;
    return _userFromRow(rows.first);
  }

  Future<UserModel?> getUserById(String id) async {
    final db = await database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return _userFromRow(rows.first);
  }

  Future<UserModel?> getSessionUser() async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'token IS NOT NULL AND token != ?',
      whereArgs: [''],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _userFromRow(rows.first);
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.update('users', {'token': ''});
  }

  /// Removes locally cached accounts — PostgreSQL is the source of truth.
  Future<void> clearLocalUsers() async {
    final db = await database;
    await db.delete('users');
  }

  UserModel _userFromRow(Map<String, dynamic> row) => UserModel(
        id: row['id'] as String,
        name: row['name'] as String,
        email: row['email'] as String,
        role: UserRoleX.fromString(row['role'] as String),
        phone: row['phone'] as String? ?? '',
        location: row['location'] as String? ?? AppConstants.defaultLocation,
        token: row['token'] as String? ?? '',
        passwordHash: row['passwordHash'] as String? ?? '',
      );

  Map<String, Object?> _listingColumns(ListingModel listing) => {
        'id': listing.id,
        'ownerId': listing.ownerId,
        'ownerName': listing.ownerName,
        'title': listing.title,
        'description': listing.description,
        'price': listing.price,
        'currency': listing.currency,
        'country': listing.country,
        'town': listing.town,
        'streetAddress': listing.streetAddress,
        'amenities': jsonEncode(listing.amenities),
        'imageUrls': jsonEncode(listing.imageUrls),
        'panoramaUrl': listing.panoramaUrl,
        'listingPurpose': listing.listingPurpose.name,
        'isAvailable': listing.isAvailable ? 1 : 0,
        'contactPhone': listing.contactPhone,
        'latitude': listing.latitude,
        'longitude': listing.longitude,
        'status': listing.status,
        'isFeatured': listing.isFeatured ? 1 : 0,
        'featuredUntil': listing.featuredUntil?.toIso8601String(),
        'featuredPaymentId': listing.featuredPaymentId,
        'timestamp': listing.timestamp.toIso8601String(),
      };

  // --- Listings ---
  Future<void> upsertListing(ListingModel listing, {Database? db}) async {
    final database = db ?? await this.database;
    await database.insert(
      'listings',
      _listingColumns(listing),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ListingModel>> getAllListings() async {
    final db = await database;
    final rows = await db.query('listings', orderBy: 'timestamp DESC');
    return rows.map(_listingFromRow).toList();
  }

  Future<ListingModel?> getListingById(String id) async {
    final db = await database;
    final rows = await db.query('listings', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return _listingFromRow(rows.first);
  }

  Future<void> deleteListing(String id) async {
    final db = await database;
    await db.delete('listings', where: 'id = ?', whereArgs: [id]);
  }

  /// Replaces the local listings table with the server snapshot so removals
  /// (deleted listings / removed photos) stay in sync on every device.
  Future<void> replaceAllListings(List<ListingModel> listings) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('listings');
      for (final listing in listings) {
        await txn.insert('listings', _listingColumns(listing));
      }
    });
  }

  ListingModel _listingFromRow(Map<String, dynamic> row) => ListingModel(
        id: row['id'] as String,
        ownerId: row['ownerId'] as String,
        ownerName: row['ownerName'] as String? ?? '',
        title: row['title'] as String,
        description: row['description'] as String? ?? '',
        price: (row['price'] as num).toDouble(),
        currency: row['currency'] as String? ?? AppConstants.defaultCurrency,
        country: row['country'] as String? ?? AppConstants.defaultCountry,
        town: row['town'] as String? ?? AppConstants.defaultTown,
        streetAddress: row['streetAddress'] as String? ?? '',
        amenities: _decodeList(row['amenities'] as String?),
        imageUrls: _decodeList(row['imageUrls'] as String?),
        panoramaUrl: row['panoramaUrl'] as String? ?? '',
        listingPurpose: ListingPurposeX.fromString(
          row['listingPurpose'] as String?,
        ),
        isAvailable: (row['isAvailable'] as int? ?? 1) == 1,
        contactPhone: row['contactPhone'] as String? ?? '',
        latitude: (row['latitude'] as num?)?.toDouble() ?? AppConstants.harareLat,
        longitude: (row['longitude'] as num?)?.toDouble() ?? AppConstants.harareLng,
        status: row['status'] as String? ?? 'active',
        isFeatured: (row['isFeatured'] as int? ?? 0) == 1,
        featuredUntil: row['featuredUntil'] != null
            ? DateTime.tryParse(row['featuredUntil'] as String)
            : null,
        featuredPaymentId: row['featuredPaymentId'] as String?,
        timestamp: DateTime.parse(row['timestamp'] as String),
      );

  List<String> _decodeList(String? json) {
    if (json == null || json.isEmpty) return [];
    return (jsonDecode(json) as List<dynamic>).map((e) => e.toString()).toList();
  }

  // --- Favorites ---
  Future<void> toggleFavorite(String tenantId, String listingId) async {
    final db = await database;
    final existing = await db.query(
      'favorites',
      where: 'tenantId = ? AND listingId = ?',
      whereArgs: [tenantId, listingId],
    );
    if (existing.isEmpty) {
      await db.insert('favorites', {
        'tenantId': tenantId,
        'listingId': listingId,
      });
    } else {
      await db.delete(
        'favorites',
        where: 'tenantId = ? AND listingId = ?',
        whereArgs: [tenantId, listingId],
      );
    }
  }

  Future<bool> isFavorite(String tenantId, String listingId) async {
    final db = await database;
    final rows = await db.query(
      'favorites',
      where: 'tenantId = ? AND listingId = ?',
      whereArgs: [tenantId, listingId],
    );
    return rows.isNotEmpty;
  }

  Future<List<String>> getFavoriteIds(String tenantId) async {
    final db = await database;
    final rows = await db.query(
      'favorites',
      where: 'tenantId = ?',
      whereArgs: [tenantId],
    );
    return rows.map((r) => r['listingId'] as String).toList();
  }

  // --- Reviews ---
  Future<void> upsertReview(ReviewModel review, {Database? db}) async {
    final database = db ?? await this.database;
    await database.insert(
      'reviews',
      {
        'id': review.id,
        'listingId': review.listingId,
        'tenantId': review.tenantId,
        'tenantName': review.tenantName,
        'rating': review.rating,
        'feedback': review.feedback,
        'timestamp': review.timestamp.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ReviewModel>> getReviewsForListing(String listingId) async {
    final db = await database;
    final rows = await db.query(
      'reviews',
      where: 'listingId = ?',
      whereArgs: [listingId],
      orderBy: 'timestamp DESC',
    );
    return rows
        .map(
          (r) => ReviewModel(
            id: r['id'] as String,
            listingId: r['listingId'] as String,
            tenantId: r['tenantId'] as String,
            tenantName: r['tenantName'] as String? ?? '',
            rating: r['rating'] as int,
            feedback: r['feedback'] as String? ?? '',
            timestamp: DateTime.parse(r['timestamp'] as String),
          ),
        )
        .toList();
  }

  // --- Saved filters ---
  Future<void> upsertSavedFilter(SavedFilterModel filter) async {
    final db = await database;
    await db.insert(
      'saved_filters',
      {
        'id': filter.id,
        'tenantId': filter.tenantId,
        'name': filter.name,
        'country': filter.country,
        'town': filter.town,
        'maxPrice': filter.maxPrice,
        'emailNotificationsEnabled':
            filter.emailNotificationsEnabled ? 1 : 0,
        'pushNotificationsEnabled': filter.pushNotificationsEnabled ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<SavedFilterModel>> getAllSavedFilters() async {
    final db = await database;
    final rows = await db.query('saved_filters');
    return rows
        .map(
          (r) => SavedFilterModel(
            id: r['id'] as String,
            tenantId: r['tenantId'] as String,
            name: r['name'] as String,
            country: r['country'] as String? ?? 'Zimbabwe',
            town: r['town'] as String? ?? 'All',
            maxPrice: (r['maxPrice'] as num?)?.toDouble(),
            emailNotificationsEnabled:
                (r['emailNotificationsEnabled'] as int? ?? 0) == 1,
            pushNotificationsEnabled:
                (r['pushNotificationsEnabled'] as int? ?? 1) == 1,
          ),
        )
        .toList();
  }

  Future<List<SavedFilterModel>> getSavedFilters(String tenantId) async {
    final db = await database;
    final rows = await db.query(
      'saved_filters',
      where: 'tenantId = ?',
      whereArgs: [tenantId],
    );
    return rows
        .map(
          (r) => SavedFilterModel(
            id: r['id'] as String,
            tenantId: r['tenantId'] as String,
            name: r['name'] as String,
            country: r['country'] as String? ?? 'Zimbabwe',
            town: r['town'] as String? ?? 'All',
            maxPrice: (r['maxPrice'] as num?)?.toDouble(),
            emailNotificationsEnabled:
                (r['emailNotificationsEnabled'] as int? ?? 0) == 1,
            pushNotificationsEnabled:
                (r['pushNotificationsEnabled'] as int? ?? 1) == 1,
          ),
        )
        .toList();
  }

  // --- Notifications ---
  Future<void> insertNotification(PropertyNotificationModel n) async {
    final db = await database;
    await db.insert('notifications', {
      'id': n.id,
      'tenantId': n.tenantId,
      'title': n.title,
      'message': n.message,
      'propertyId': n.propertyId,
      'isRead': n.isRead ? 1 : 0,
      'timestamp': n.timestamp.toIso8601String(),
    });
  }

  Future<List<PropertyNotificationModel>> getNotifications(
    String tenantId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'notifications',
      where: 'tenantId = ?',
      whereArgs: [tenantId],
      orderBy: 'timestamp DESC',
    );
    return rows.map(_notificationFromRow).toList();
  }

  Future<void> markNotificationRead(String id) async {
    final db = await database;
    await db.update('notifications', {'isRead': 1}, where: 'id = ?', whereArgs: [id]);
  }

  PropertyNotificationModel _notificationFromRow(Map<String, dynamic> r) =>
      PropertyNotificationModel(
        id: r['id'] as String,
        tenantId: r['tenantId'] as String,
        title: r['title'] as String? ?? '',
        message: r['message'] as String? ?? '',
        propertyId: r['propertyId'] as String? ?? '',
        isRead: (r['isRead'] as int? ?? 0) == 1,
        timestamp: DateTime.parse(r['timestamp'] as String),
      );

  // --- Inquiries ---
  Future<void> insertInquiry(InquiryModel inquiry) async {
    final db = await database;
    await db.insert(
      'inquiries',
      {
        'id': inquiry.id,
        'tenantId': inquiry.tenantId,
        'listingId': inquiry.listingId,
        'listingTitle': inquiry.listingTitle,
        'agentName': inquiry.agentName,
        'agentEmail': inquiry.agentEmail,
        'message': inquiry.message,
        'timestamp': inquiry.timestamp.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<InquiryModel>> getInquiriesForTenant(
    String tenantId, {
    String? email,
    String? name,
  }) async {
    final db = await database;
    final emailNeedle = email?.trim() ?? '';
    final nameNeedle = name?.trim() ?? '';
    if (emailNeedle.isNotEmpty || nameNeedle.isNotEmpty) {
      final rows = await db.query(
        'inquiries',
        where: 'tenantId = ? OR '
            '(? != "" AND LOWER(agentEmail) = LOWER(?)) OR '
            '(? != "" AND LOWER(agentName) = LOWER(?))',
        whereArgs: [
          tenantId,
          emailNeedle,
          emailNeedle,
          nameNeedle,
          nameNeedle,
        ],
        orderBy: 'timestamp DESC',
      );
      return rows.map(_inquiryFromRow).toList();
    }
    final rows = await db.query(
      'inquiries',
      where: 'tenantId = ?',
      whereArgs: [tenantId],
      orderBy: 'timestamp DESC',
    );
    return rows.map(_inquiryFromRow).toList();
  }

  Future<List<InquiryModel>> getInquiriesForOwner(String ownerId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT i.* FROM inquiries i
      INNER JOIN listings l ON i.listingId = l.id
      WHERE l.ownerId = ?
      ORDER BY i.timestamp DESC
    ''', [ownerId]);
    return rows.map(_inquiryFromRow).toList();
  }

  Future<List<InquiryModel>> getInquiriesForListing(String listingId) async {
    final db = await database;
    final rows = await db.query(
      'inquiries',
      where: 'listingId = ?',
      whereArgs: [listingId],
      orderBy: 'timestamp ASC',
    );
    return rows.map(_inquiryFromRow).toList();
  }

  InquiryModel _inquiryFromRow(Map<String, dynamic> r) => InquiryModel(
        id: r['id'] as String,
        tenantId: r['tenantId'] as String,
        listingId: r['listingId'] as String,
        listingTitle: r['listingTitle'] as String? ?? '',
        agentName: r['agentName'] as String? ?? '',
        agentEmail: r['agentEmail'] as String? ?? '',
        message: r['message'] as String? ?? '',
        timestamp: DateTime.parse(r['timestamp'] as String),
      );

  // --- Chat ---
  Future<void> insertChatMessage(ChatMessageModel msg) async {
    final db = await database;
    await db.insert(
      'chat_messages',
      {
        'id': msg.id,
        'listingId': msg.listingId,
        'senderId': msg.senderId,
        'senderName': msg.senderName,
        'message': msg.message,
        'timestamp': msg.timestamp.toIso8601String(),
        'isFromOwner': msg.isFromOwner ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ChatMessageModel>> getChatMessages(String listingId) async {
    final db = await database;
    final rows = await db.query(
      'chat_messages',
      where: 'listingId = ?',
      whereArgs: [listingId],
      orderBy: 'timestamp ASC',
    );
    return rows.map(_chatFromRow).toList();
  }

  Future<List<String>> getListingIdsWithChatMessages() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT DISTINCT listingId FROM chat_messages',
    );
    return rows.map((r) => r['listingId'] as String).toList();
  }

  ChatMessageModel _chatFromRow(Map<String, dynamic> r) => ChatMessageModel(
        id: r['id'] as String,
        listingId: r['listingId'] as String,
        senderId: r['senderId'] as String,
        senderName: r['senderName'] as String? ?? '',
        message: r['message'] as String? ?? '',
        timestamp: DateTime.parse(r['timestamp'] as String),
        isFromOwner: (r['isFromOwner'] as int? ?? 0) == 1,
      );

  // --- Recent searches ---
  Future<void> addRecentSearch(String query) async {
    if (query.trim().isEmpty) return;
    final db = await database;
    await db.insert('recent_searches', {
      'query': query.trim(),
      'timestamp': DateTime.now().toIso8601String(),
    });
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM recent_searches'),
    );
    if ((count ?? 0) > AppConstants.maxRecentSearches) {
      await db.rawDelete('''
        DELETE FROM recent_searches WHERE id NOT IN (
          SELECT id FROM recent_searches ORDER BY timestamp DESC LIMIT ?
        )
      ''', [AppConstants.maxRecentSearches]);
    }
  }

  Future<List<String>> getRecentSearches() async {
    final db = await database;
    final rows = await db.query(
      'recent_searches',
      orderBy: 'timestamp DESC',
      limit: AppConstants.maxRecentSearches,
    );
    return rows.map((r) => r['query'] as String).toList();
  }
}
