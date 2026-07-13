import 'package:equatable/equatable.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';

class SearchFilter extends Equatable {
  const SearchFilter({
    this.query = '',
    this.town = 'All',
    this.country = AppConstants.defaultCountry,
    this.minPrice,
    this.maxPrice,
    this.propertyType,
    this.bedrooms,
    this.amenities = const [],
    this.availableOnly = true,
    this.internationalView = false,
    this.listingPurpose,
  });

  final String query;
  final String town;
  final String country;
  final double? minPrice;
  final double? maxPrice;
  final PropertyType? propertyType;
  final int? bedrooms;
  final List<String> amenities;
  final bool availableOnly;
  final bool internationalView;
  final ListingPurpose? listingPurpose;

  SearchFilter copyWith({
    String? query,
    String? town,
    String? country,
    double? minPrice,
    double? maxPrice,
    PropertyType? propertyType,
    int? bedrooms,
    List<String>? amenities,
    bool? availableOnly,
    bool? internationalView,
    ListingPurpose? listingPurpose,
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
    bool clearPropertyType = false,
    bool clearBedrooms = false,
    bool clearListingPurpose = false,
  }) {
    return SearchFilter(
      query: query ?? this.query,
      town: town ?? this.town,
      country: country ?? this.country,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      propertyType:
          clearPropertyType ? null : (propertyType ?? this.propertyType),
      bedrooms: clearBedrooms ? null : (bedrooms ?? this.bedrooms),
      amenities: amenities ?? this.amenities,
      availableOnly: availableOnly ?? this.availableOnly,
      internationalView: internationalView ?? this.internationalView,
      listingPurpose: clearListingPurpose
          ? null
          : (listingPurpose ?? this.listingPurpose),
    );
  }

  bool matches(ListingModel listing) {
    if (availableOnly && !listing.isAvailable) return false;
    if (internationalView) {
      if (listing.country == 'Zimbabwe') return false;
    } else if (listing.country.toLowerCase() != 'zimbabwe') {
      return false;
    }
    if (listingPurpose != null && listing.listingPurpose != listingPurpose) {
      return false;
    }
    if (town != 'All' && town.trim().isNotEmpty) {
      final townFilter = town.trim().toLowerCase();
      final listingTown = listing.town.toLowerCase();
      if (!listingTown.contains(townFilter) &&
          !townFilter.contains(listingTown)) {
        return false;
      }
    }
    // Free-text query only when it is not just the selected town name.
    if (query.isNotEmpty) {
      final q = query.trim().toLowerCase();
      final townKey = town.trim().toLowerCase();
      final isTownOnlyQuery = town != 'All' &&
          townKey.isNotEmpty &&
          (q == townKey || townKey.contains(q) || q.contains(townKey));
      if (!isTownOnlyQuery) {
        final haystack =
            '${listing.title} ${listing.description} ${listing.town} ${listing.streetAddress}'
                .toLowerCase();
        if (!haystack.contains(q)) return false;
      }
    }
    if (country != 'All' &&
        listing.country.toLowerCase() != country.toLowerCase()) {
      return false;
    }
    if (minPrice != null && listing.price < minPrice!) return false;
    if (maxPrice != null && listing.price > maxPrice!) return false;
    if (propertyType != null && listing.propertyType != propertyType) {
      return false;
    }
    if (bedrooms != null && listing.bedrooms != bedrooms) return false;
    for (final amenity in amenities) {
      if (!listing.amenities.contains(amenity)) return false;
    }
    return true;
  }

  @override
  List<Object?> get props => [
        query,
        town,
        country,
        minPrice,
        maxPrice,
        propertyType,
        bedrooms,
        amenities,
        availableOnly,
        internationalView,
        listingPurpose,
      ];
}
