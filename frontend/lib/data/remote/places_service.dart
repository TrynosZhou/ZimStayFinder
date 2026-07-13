import 'package:dio/dio.dart';
import 'package:zimstay_finder/core/config/env_config.dart';

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.description,
    required this.placeId,
  });

  final String description;
  final String placeId;
}

class PlaceDetails {
  const PlaceDetails({
    required this.formattedAddress,
    required this.latitude,
    required this.longitude,
    this.town = '',
  });

  final String formattedAddress;
  final double latitude;
  final double longitude;
  final String town;
}

class PlacesService {
  PlacesService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;
  static const _baseUrl = 'https://maps.googleapis.com/maps/api/place';

  Future<List<PlaceSuggestion>> autocomplete(String input) async {
    if (!EnvConfig.hasMapsKey || input.trim().length < 3) return [];
    try {
      final response = await _dio.get(
        '$_baseUrl/autocomplete/json',
        queryParameters: {
          'input': input,
          'components': 'country:zw',
          'key': EnvConfig.mapsApiKey,
        },
      );
      final predictions = response.data['predictions'] as List<dynamic>? ?? [];
      return predictions
          .map(
            (p) => PlaceSuggestion(
              description: p['description'] as String? ?? '',
              placeId: p['place_id'] as String? ?? '',
            ),
          )
          .where((s) => s.description.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<PlaceDetails?> getPlaceDetails(String placeId) async {
    if (!EnvConfig.hasMapsKey) return null;
    try {
      final response = await _dio.get(
        '$_baseUrl/details/json',
        queryParameters: {
          'place_id': placeId,
          'fields': 'formatted_address,geometry,address_components',
          'key': EnvConfig.mapsApiKey,
        },
      );
      final result = response.data['result'] as Map<String, dynamic>?;
      if (result == null) return null;
      final geometry = result['geometry'] as Map<String, dynamic>;
      final location = geometry['location'] as Map<String, dynamic>;
      final components = result['address_components'] as List<dynamic>? ?? [];
      var town = '';
      for (final c in components) {
        final types = (c['types'] as List<dynamic>).cast<String>();
        if (types.contains('locality') || types.contains('sublocality')) {
          town = c['long_name'] as String? ?? '';
          break;
        }
      }
      return PlaceDetails(
        formattedAddress: result['formatted_address'] as String? ?? '',
        latitude: (location['lat'] as num).toDouble(),
        longitude: (location['lng'] as num).toDouble(),
        town: town,
      );
    } catch (_) {
      return null;
    }
  }
}
