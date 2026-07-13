import 'package:dio/dio.dart';
import 'package:zimstay_finder/core/config/env_config.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';

class GeminiService {
  GeminiService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  Future<String> generateDescription({
    required String title,
    required String propertyType,
    required String town,
    required double price,
    required List<String> amenities,
  }) async {
    final prompt = '''
Write a 100-150 word rental listing description for a $propertyType in $town, Zimbabwe.
Title: $title
Price: USD \$$price/month
Amenities: ${amenities.join(', ')}
Mention local context like load shedding solutions, borehole water, and neighbourhood appeal.
Return only the description text.
''';
    return _generate(prompt, _fallbackDescription(title, town, amenities));
  }

  Future<String> generateCatchySummary({
    required String title,
    required String town,
    required double price,
    required List<String> amenities,
  }) async {
    final prompt = '''
Create a catchy marketing summary with 3 bullet points for this rental:
$title in $town at USD \$$price/month.
Amenities: ${amenities.join(', ')}.
Format: one headline sentence, then 3 bullet points starting with •
''';
    return _generate(prompt, _fallbackSummary(title, town, price, amenities));
  }

  Future<String> generateMarketInsights({
    required String town,
    required List<double> prices,
  }) async {
    final avg = prices.isEmpty
        ? 0.0
        : prices.reduce((a, b) => a + b) / prices.length;
    final prompt = '''
Provide brief rental market commentary (3-4 sentences) for $town, Zimbabwe.
Average rent in sample: USD \$${avg.toStringAsFixed(0)}.
Mention trends for tenants and landlords.
''';
    return _generate(
      prompt,
      'Rental demand in $town remains steady. Average listings sit around '
      '\$${avg.toStringAsFixed(0)}/month. Properties with borehole and solar '
      'backup attract premium interest during load shedding season.',
    );
  }

  Future<double> fetchCurrentZwgExchangeRate() async {
    if (!EnvConfig.hasGeminiKey) return 13.5;
    try {
      final prompt =
          'Return ONLY a single number: the current approximate USD to ZWG (Zimbabwe Gold) exchange rate. No text.';
      final text = await _generate(prompt, '13.5');
      final match = RegExp(r'[\d.]+').firstMatch(text);
      return double.tryParse(match?.group(0) ?? '') ?? 13.5;
    } catch (_) {
      return 13.5;
    }
  }

  Future<String> generateLandlordChatReply({
    required ListingModel listing,
    required String tenantMessage,
    required String fallback,
  }) async {
    final priceLabel = listing.isForSale
        ? '${listing.currency} ${listing.price.toStringAsFixed(0)} sale'
        : '${listing.currency} ${listing.price.toStringAsFixed(0)}/month rent';
    final prompt = '''
You are ${listing.ownerName}, a Zimbabwe property owner replying in ZimStay Finder chat.
Reply in 2-4 short sentences, friendly and professional. Answer the tenant's actual question.
Use ONLY these listing facts (do not invent amenities or prices):
- Title: ${listing.title}
- Purpose: ${listing.isForSale ? 'for sale' : 'to let / rent'}
- Price: $priceLabel
- Town: ${listing.town}, ${listing.country}
- Address: ${listing.streetAddress}
- Available: ${listing.isAvailable}
- Bedrooms (approx): ${listing.bedrooms}
- Amenities: ${listing.amenities.isEmpty ? 'not listed' : listing.amenities.join(', ')}
- Contact phone: ${listing.contactPhone.isEmpty ? 'chat only' : listing.contactPhone}
- Description: ${listing.description}

Tenant message:
"$tenantMessage"

Return only the reply text, no quotes or labels.
''';
    return _generate(prompt, fallback);
  }

  Future<String> _generate(String prompt, String fallback) async {
    if (!EnvConfig.hasGeminiKey) return fallback;
    try {
      final response = await _dio.post(
        '${AppConstants.geminiBaseUrl}?key=${EnvConfig.geminiApiKey}',
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
        },
        options: Options(
          headers: {'Content-Type': 'application/json'},
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      final candidates = response.data['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) return fallback;
      final parts = candidates[0]['content']['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) return fallback;
      return (parts[0]['text'] as String?)?.trim() ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  String _fallbackDescription(String title, String town, List<String> amenities) {
    return 'Discover $title in $town — a well-maintained rental ideal for families '
        'and professionals. Enjoy ${amenities.take(3).join(', ')} and peace of mind '
        'during load shedding with reliable utilities. Close to schools, shops, and '
        'main roads. Contact the landlord to arrange a viewing today.';
  }

  String _fallbackSummary(
    String title,
    String town,
    double price,
    List<String> amenities,
  ) {
    return '$title — your next home in $town from \$${price.toStringAsFixed(0)}/mo\n'
        '• ${amenities.isNotEmpty ? amenities.first : 'Prime location'} in $town\n'
        '• USD pricing with flexible viewing times\n'
        '• Borehole & solar-ready for Zimbabwe living';
  }
}
