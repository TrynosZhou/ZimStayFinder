import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zimstay_finder/data/remote/gemini_service.dart';
import 'package:zimstay_finder/data/remote/places_service.dart';

final geminiServiceProvider = Provider<GeminiService>((ref) => GeminiService());
final placesServiceProvider = Provider<PlacesService>((ref) => PlacesService());
