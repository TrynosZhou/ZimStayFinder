import 'package:flutter_test/flutter_test.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/utils/listing_parser.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/domain/models/search_filter.dart';

void main() {
  group('ListingParser', () {
    test('infers property type from title', () {
      expect(
        ListingParser.inferPropertyType('2-bed Apartment in CBD', ''),
        PropertyType.apartment,
      );
      expect(
        ListingParser.inferPropertyType('Cozy Cottage', 'mountain cabin'),
        PropertyType.cottage,
      );
    });

    test('parses bedrooms from text', () {
      expect(
        ListingParser.parseBedrooms('3-bedroom house', ''),
        3,
      );
      expect(
        ListingParser.parseBedrooms('2 bed flat', ''),
        2,
      );
    });
  });

  group('VoiceSearchParser', () {
    test('parses voice query', () {
      final result = VoiceSearchParser.parse(
        '3-bedroom houses in Harare under 500 dollars',
      );
      expect(result['town'], 'Harare');
      expect(result['maxPrice'], 500.0);
      expect(result['bedrooms'], 3);
    });
  });

  group('SearchFilter', () {
    test('matches listing by town and price', () {
      const filter = SearchFilter(town: 'Harare', maxPrice: 900);
      final listing = ListingModel(
        id: '1',
        ownerId: 'o',
        ownerName: 'Owner',
        title: 'House in Harare',
        description: '3-bedroom',
        price: 850,
        town: 'Harare',
        timestamp: DateTime(2024),
      );
      expect(filter.matches(listing), isTrue);
    });

    test('matches listing by town case-insensitively', () {
      const filter = SearchFilter(town: 'harare');
      final listing = ListingModel(
        id: '3',
        ownerId: 'o',
        ownerName: 'Owner',
        title: 'House in Borrowdale',
        description: '3-bedroom',
        price: 850,
        town: 'Harare',
        timestamp: DateTime(2024),
      );
      expect(filter.matches(listing), isTrue);
    });

    test('excludes international when Zimbabwe view', () {
      const filter = SearchFilter(internationalView: false);
      final listing = ListingModel(
        id: '2',
        ownerId: 'o',
        ownerName: 'Owner',
        title: 'London flat',
        description: '',
        price: 2000,
        country: 'United Kingdom',
        town: 'London',
        timestamp: DateTime(2024),
      );
      expect(filter.matches(listing), isFalse);
    });
  });

  group('ListingValidator', () {
    test('validates Zimbabwe phone', () {
      expect(ListingValidator.phone('+263771234567'), isNull);
      expect(ListingValidator.phone('0771234567'), isNotNull);
    });

    test('validates price range', () {
      expect(ListingValidator.price('500'), isNull);
      expect(ListingValidator.price('2000000'), isNotNull);
    });
  });
}
