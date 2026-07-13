import 'package:equatable/equatable.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/utils/listing_parser.dart';

class ListingModel extends Equatable {
  const ListingModel({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.title,
    required this.description,
    required this.price,
    this.currency = AppConstants.defaultCurrency,
    this.country = AppConstants.defaultCountry,
    this.town = AppConstants.defaultTown,
    this.streetAddress = '',
    this.amenities = const [],
    this.imageUrls = const [],
    this.panoramaUrl = '',
    this.listingPurpose = ListingPurpose.rent,
    this.isAvailable = true,
    this.contactPhone = '',
    this.latitude = AppConstants.harareLat,
    this.longitude = AppConstants.harareLng,
    this.status = 'active',
    this.isFeatured = false,
    this.featuredUntil,
    this.featuredPaymentId,
    required this.timestamp,
  });

  final String id;
  final String ownerId;
  final String ownerName;
  final String title;
  final String description;
  final double price;
  final String currency;
  final String country;
  final String town;
  final String streetAddress;
  final List<String> amenities;
  final List<String> imageUrls;
  final String panoramaUrl;
  final ListingPurpose listingPurpose;
  final bool isAvailable;
  final String contactPhone;
  final double latitude;
  final double longitude;
  final String status;
  final bool isFeatured;
  final DateTime? featuredUntil;
  final String? featuredPaymentId;
  final DateTime timestamp;

  bool get hasPanorama => panoramaUrl.isNotEmpty;

  bool get isForRent => listingPurpose == ListingPurpose.rent;

  bool get isForSale => listingPurpose == ListingPurpose.sale;

  bool get isActivelyFeatured {
    if (!isFeatured) return false;
    if (featuredUntil == null) return true;
    return featuredUntil!.isAfter(DateTime.now());
  }

  /// Only http(s) URLs can be rendered by network image widgets.
  List<String> get viewableImageUrls => imageUrls
      .where((u) => u.startsWith('http://') || u.startsWith('https://'))
      .toList();

  PropertyType get propertyType =>
      ListingParser.inferPropertyType(title, description);

  int get bedrooms => ListingParser.parseBedrooms(title, description);

  String get propertyTypeLabel => propertyType.label;

  String get purposeLabel => listingPurpose.label;

  String get fullAddress => '$streetAddress, $town, $country';

  ListingModel copyWith({
    String? id,
    String? ownerId,
    String? ownerName,
    String? title,
    String? description,
    double? price,
    String? currency,
    String? country,
    String? town,
    String? streetAddress,
    List<String>? amenities,
    List<String>? imageUrls,
    String? panoramaUrl,
    ListingPurpose? listingPurpose,
    bool? isAvailable,
    String? contactPhone,
    double? latitude,
    double? longitude,
    String? status,
    bool? isFeatured,
    DateTime? featuredUntil,
    String? featuredPaymentId,
    DateTime? timestamp,
    bool clearFeaturedUntil = false,
  }) {
    return ListingModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      country: country ?? this.country,
      town: town ?? this.town,
      streetAddress: streetAddress ?? this.streetAddress,
      amenities: amenities ?? this.amenities,
      imageUrls: imageUrls ?? this.imageUrls,
      panoramaUrl: panoramaUrl ?? this.panoramaUrl,
      listingPurpose: listingPurpose ?? this.listingPurpose,
      isAvailable: isAvailable ?? this.isAvailable,
      contactPhone: contactPhone ?? this.contactPhone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      status: status ?? this.status,
      isFeatured: isFeatured ?? this.isFeatured,
      featuredUntil:
          clearFeaturedUntil ? null : (featuredUntil ?? this.featuredUntil),
      featuredPaymentId: featuredPaymentId ?? this.featuredPaymentId,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'title': title,
        'description': description,
        'price': price,
        'currency': currency,
        'country': country,
        'town': town,
        'streetAddress': streetAddress,
        'amenities': amenities,
        'imageUrls': imageUrls,
        'panoramaUrl': panoramaUrl,
        'listingPurpose': listingPurpose.name,
        'isAvailable': isAvailable,
        'contactPhone': contactPhone,
        'latitude': latitude,
        'longitude': longitude,
        'status': status,
        'isFeatured': isFeatured,
        'featuredUntil': featuredUntil?.toIso8601String(),
        'featuredPaymentId': featuredPaymentId,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ListingModel.fromJson(Map<String, dynamic> json) => ListingModel(
        id: json['id'] as String,
        ownerId: json['ownerId'] as String,
        ownerName: json['ownerName'] as String? ?? '',
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        price: (json['price'] as num).toDouble(),
        currency: json['currency'] as String? ?? AppConstants.defaultCurrency,
        country: json['country'] as String? ?? AppConstants.defaultCountry,
        town: json['town'] as String? ?? AppConstants.defaultTown,
        streetAddress: json['streetAddress'] as String? ?? '',
        amenities: (json['amenities'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        imageUrls: (json['imageUrls'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        panoramaUrl: json['panoramaUrl'] as String? ?? '',
        listingPurpose: ListingPurposeX.fromString(
          json['listingPurpose'] as String?,
        ),
        isAvailable: json['isAvailable'] as bool? ?? true,
        contactPhone: json['contactPhone'] as String? ?? '',
        latitude: (json['latitude'] as num?)?.toDouble() ??
            AppConstants.harareLat,
        longitude: (json['longitude'] as num?)?.toDouble() ??
            AppConstants.harareLng,
        status: json['status'] as String? ?? 'active',
        isFeatured: json['isFeatured'] == true || json['isFeatured'] == 1,
        featuredUntil: json['featuredUntil'] != null
            ? DateTime.tryParse(json['featuredUntil'].toString())
            : null,
        featuredPaymentId: json['featuredPaymentId'] as String?,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );

  @override
  List<Object?> get props =>
      [id, title, price, town, isAvailable, listingPurpose, isFeatured];
}
