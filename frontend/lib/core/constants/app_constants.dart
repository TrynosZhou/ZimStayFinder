/// Zimbabwe-focused constants for ZimStay Finder.
class AppConstants {
  AppConstants._();

  static const String appName = 'ZimStay Finder';
  static const String appTagline =
      'Find homes to let or for sale across Zimbabwe';
  static const String appPurpose =
      'ZimStay Finder connects property owners with tenants and buyers. '
      'Owners publish homes to let or for sale with photos, amenities, and '
      'contact details. Tenants and prospective customers search by town, '
      'browse listings, call or WhatsApp owners directly, send inquiries, '
      'and save favourites — whether online or offline.';
  static const String appVersion = '1.0.0';

  static const String developerName = 'Trynos Zhou';
  static const String developerQualification =
      'BSc Information Systems (Computer Science)';
  static const String developerTitle = 'Fullstack Software Engineer';
  static const String developerPhotoAsset =
      'assets/images/developer_trynos_zhou.png';
  static const String developerPhone = '+263 777751301';
  static const String developerWhatsApp = '+263 777751301';
  /// Optional contact / portfolio URL opened when the developer name is tapped.
  /// Leave empty to show the credit without an external link.
  static const String developerLinkUrl = '';

  static const List<String> zimbabweTowns = [
    'All',
    'Harare',
    'Bulawayo',
    'Mutare',
    'Gweru',
    'Masvingo',
    'Victoria Falls',
    'Kwekwe',
    'Marondera',
  ];

  static const List<String> internationalCountries = [
    'Zimbabwe',
    'United Kingdom',
    'South Africa',
    'United States',
    'Australia',
    'Kenya',
  ];

  static const List<String> amenities = [
    'Borehole',
    'Solar backup',
    'Fenced',
    'Parking',
    'Pets Allowed',
    'Wi-Fi',
  ];

  static const List<String> propertyTypes = [
    'House',
    'Apartment',
    'Cottage',
    'Room',
  ];

  static const double zimbabweCenterLat = -19.0154;
  static const double zimbabweCenterLng = 29.1549;
  static const double harareLat = -17.8252;
  static const double harareLng = 31.0335;
  static const double defaultZoom = 6.0;

  static const double minPrice = 0;
  static const double maxPrice = 1000000;
  static const String defaultCurrency = 'USD';
  static const String alternateCurrency = 'ZWG';
  static const String defaultLocation = 'Harare, Zimbabwe';
  static const String defaultCountry = 'Zimbabwe';
  static const String defaultTown = 'Harare';

  static const int maxRecentSearches = 10;
  /// Free basic listings: max photos per property (Phase 1 monetization).
  static const int maxListingPhotos = 5;
  static const int jwtExpiryHours = 24;
  static const int syncDebounceMs = 500;

  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  static const String phoneRegex = r'^\+263\d{7,12}$';
}

enum UserRole { tenant, owner }

enum PropertyType { house, apartment, cottage, room }

/// Rent (to let) or sale listing.
enum ListingPurpose { rent, sale }

enum SyncStatus { idle, syncing, success, error }

enum ViewMode { list, map, trends }

extension UserRoleX on UserRole {
  String get label => name[0].toUpperCase() + name.substring(1);

  String get description {
    switch (this) {
      case UserRole.tenant:
        return 'Search and view properties available to rent or buy';
      case UserRole.owner:
        return 'List properties to let or for sale';
    }
  }

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (r) => r.name == value.toLowerCase(),
      orElse: () => UserRole.tenant,
    );
  }
}

extension PropertyTypeX on PropertyType {
  String get label {
    switch (this) {
      case PropertyType.house:
        return 'House';
      case PropertyType.apartment:
        return 'Apartment';
      case PropertyType.cottage:
        return 'Cottage';
      case PropertyType.room:
        return 'Room';
    }
  }

  static PropertyType fromString(String value) {
    return PropertyType.values.firstWhere(
      (t) => t.name == value.toLowerCase(),
      orElse: () => PropertyType.house,
    );
  }
}

extension ListingPurposeX on ListingPurpose {
  String get label {
    switch (this) {
      case ListingPurpose.rent:
        return 'To Let';
      case ListingPurpose.sale:
        return 'For Sale';
    }
  }

  String get priceLabel {
    switch (this) {
      case ListingPurpose.rent:
        return 'Monthly rent (USD)';
      case ListingPurpose.sale:
        return 'Sale price (USD)';
    }
  }

  static ListingPurpose fromString(String? value) {
    return ListingPurpose.values.firstWhere(
      (p) => p.name == value?.toLowerCase(),
      orElse: () => ListingPurpose.rent,
    );
  }
}
