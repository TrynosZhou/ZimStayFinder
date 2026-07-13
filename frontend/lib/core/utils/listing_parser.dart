import 'package:zimstay_finder/core/constants/app_constants.dart';

/// Parses property metadata from listing text.
class ListingParser {
  ListingParser._();

  static PropertyType inferPropertyType(String title, String description) {
    final text = '${title.toLowerCase()} ${description.toLowerCase()}';
    if (text.contains('apartment') || text.contains('flat')) {
      return PropertyType.apartment;
    }
    if (text.contains('cottage') || text.contains('cabin')) {
      return PropertyType.cottage;
    }
    if (text.contains('room') || text.contains('bedsit')) {
      return PropertyType.room;
    }
    return PropertyType.house;
  }

  static int parseBedrooms(String title, String description) {
    final text = '${title.toLowerCase()} ${description.toLowerCase()}';
    final patterns = [
      RegExp(r'(\d+)\s*[-]?\s*bed(room)?'),
      RegExp(r'(\d+)\s*br\b'),
      RegExp(r'(\d+)\s*bedroom'),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final n = int.tryParse(match.group(1) ?? '');
        if (n != null && n > 0 && n < 20) return n;
      }
    }
    return 2;
  }
}

/// Voice / NLP search query parser.
class VoiceSearchParser {
  VoiceSearchParser._();

  static Map<String, dynamic> parse(String query) {
    final lower = query.toLowerCase();
    final result = <String, dynamic>{
      'query': query,
      'town': null,
      'maxPrice': null,
      'bedrooms': null,
      'propertyType': null,
    };

    for (final town in AppConstants.zimbabweTowns) {
      if (town != 'All' && lower.contains(town.toLowerCase())) {
        result['town'] = town;
        break;
      }
    }

    // Also match partial town names (e.g. "harare", "muta")
    if (result['town'] == null) {
      for (final town in AppConstants.zimbabweTowns) {
        if (town == 'All') continue;
        final t = town.toLowerCase();
        if (t.startsWith(lower) || lower.startsWith(t)) {
          result['town'] = town;
          break;
        }
      }
    }

    final priceMatch = RegExp(
      r'under\s+(\d+)|below\s+(\d+)|less than\s+(\d+)|\$(\d+)',
    ).firstMatch(lower);
    if (priceMatch != null) {
      final price = priceMatch.group(1) ??
          priceMatch.group(2) ??
          priceMatch.group(3) ??
          priceMatch.group(4);
      result['maxPrice'] = double.tryParse(price ?? '');
    }

    final bedMatch = RegExp(r'(\d+)\s*[-]?\s*bed').firstMatch(lower);
    if (bedMatch != null) {
      result['bedrooms'] = int.tryParse(bedMatch.group(1) ?? '');
    }

    for (final type in AppConstants.propertyTypes) {
      if (lower.contains(type.toLowerCase())) {
        result['propertyType'] = type;
        break;
      }
    }

    return result;
  }
}

/// Resolves a town/city name from free-text search input.
class TownSearchResolver {
  TownSearchResolver._();

  static const knownTowns = [
    ...AppConstants.zimbabweTowns,
    'London',
    'Cape Town',
    'Nairobi',
    'Johannesburg',
    'Pretoria',
    'Sydney',
    'Melbourne',
    'New York',
  ];

  /// Returns the best matching town label, or the trimmed input if no known match.
  static String? resolve(String input) {
    final q = input.trim().toLowerCase();
    if (q.isEmpty) return null;

    // Prefer exact match first.
    for (final town in knownTowns) {
      if (town == 'All') continue;
      if (town.toLowerCase() == q) return town;
    }

    // Then prefer the longest town name that starts with / contains the query.
    String? best;
    for (final town in knownTowns) {
      if (town == 'All') continue;
      final t = town.toLowerCase();
      if (t.startsWith(q) || t.contains(q)) {
        if (best == null || town.length > best.length) best = town;
      }
    }
    if (best != null) return best;

    return input.trim();
  }

  static List<String> suggestions(String input) {
    final q = input.trim().toLowerCase();
    if (q.isEmpty) {
      return AppConstants.zimbabweTowns.where((t) => t != 'All').toList();
    }
    return knownTowns
        .where((t) => t != 'All' && t.toLowerCase().contains(q))
        .toList();
  }
}

/// Validates owner listing form fields.
class ListingValidator {
  ListingValidator._();

  static String? title(String? value) {
    if (value == null || value.trim().isEmpty) return 'Title is required';
    return null;
  }

  static String? price(String? value) {
    if (value == null || value.trim().isEmpty) return 'Price is required';
    final p = double.tryParse(value);
    if (p == null) return 'Enter a valid price';
    if (p <= AppConstants.minPrice || p > AppConstants.maxPrice) {
      return 'Price must be between \$1 and \$1,000,000';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Phone is required';
    if (!value.isValidZimPhone) {
      return 'Use +263 format (7–15 digits after country code)';
    }
    return null;
  }

  static String? requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }
}

extension on String {
  bool get isValidZimPhone {
    final cleaned = replaceAll(RegExp(r'[\s\-()]'), '');
    return RegExp(AppConstants.phoneRegex).hasMatch(cleaned);
  }
}
