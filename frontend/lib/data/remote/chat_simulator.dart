import 'package:uuid/uuid.dart';
import 'package:zimstay_finder/data/remote/gemini_service.dart';
import 'package:zimstay_finder/domain/models/chat_message_model.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';

/// Simulated landlord replies for tenant chat when the real owner is offline.
/// Prefers Gemini when configured; otherwise builds a contextual rule-based reply
/// from the listing details and the tenant's message.
class ChatSimulator {
  ChatSimulator._();

  static final _uuid = const Uuid();

  static Future<ChatMessageModel?> generateReply({
    required ListingModel listing,
    required String tenantMessage,
    GeminiService? gemini,
  }) async {
    final trimmed = tenantMessage.trim();
    if (trimmed.isEmpty) return null;

    final text = gemini != null
        ? await gemini.generateLandlordChatReply(
            listing: listing,
            tenantMessage: trimmed,
            fallback: _ruleBasedReply(listing, trimmed),
          )
        : _ruleBasedReply(listing, trimmed);

    return ChatMessageModel(
      id: _uuid.v4(),
      listingId: listing.id,
      senderId: listing.ownerId,
      senderName: listing.ownerName,
      message: text,
      timestamp: DateTime.now(),
      isFromOwner: true,
    );
  }

  static String _ruleBasedReply(ListingModel listing, String tenantMessage) {
    final lower = tenantMessage.toLowerCase();
    final priceLabel = listing.isForSale
        ? '${listing.currency} ${listing.price.toStringAsFixed(0)} (sale price)'
        : '${listing.currency} ${listing.price.toStringAsFixed(0)}/month';
    final beds = listing.bedrooms;
    final amenities = listing.amenities.isEmpty
        ? 'standard fittings'
        : listing.amenities.take(4).join(', ');
    final purpose = listing.isForSale ? 'for sale' : 'to let';
    final availability = listing.isAvailable
        ? 'still available'
        : 'currently marked as unavailable';

    // More info / details (check before greetings so "hello, more info?" is answered)
    if (_matches(lower, const [
      'more info',
      'more information',
      'details',
      'tell me more',
      'information',
      'describe',
      'about the',
      'what can you tell',
    ])) {
      final desc = listing.description.trim().isEmpty
          ? 'a ${listing.propertyTypeLabel.toLowerCase()} $purpose in ${listing.town}'
          : listing.description.trim();
      final shortDesc = desc.length > 180 ? '${desc.substring(0, 177)}...' : desc;
      return 'Here is more about "${listing.title}": $shortDesc '
          '${beds > 0 ? "It has $beds bedroom(s). " : ""}'
          'Listed at $priceLabel in ${listing.town}. '
          'Amenities include $amenities. '
          '${listing.isAvailable ? "It is available now. " : "Please note it may no longer be available. "}'
          'Would you like to arrange a viewing or ask about the deposit?';
    }

    // Greetings
    if (_matches(lower, const [
      'hello',
      'hi ',
      'hi,',
      'hey',
      'good morning',
      'good afternoon',
      'good evening',
    ])) {
      return 'Hello! Thanks for messaging about "${listing.title}" in '
          '${listing.town}. It is $purpose at $priceLabel and is $availability. '
          'What would you like to know — price, viewing, amenities, or location?';
    }

    // Price / rent / cost / sale amount
    if (_matches(lower, const [
      'price',
      'rent',
      'cost',
      'how much',
      'fee',
      'charge',
      'expensive',
      'cheap',
      'afford',
    ])) {
      if (listing.isForSale) {
        return 'The asking price for "${listing.title}" in ${listing.town} is '
            '$priceLabel. That is the full sale price shown on the listing. '
            'I can also discuss payment terms if you are seriously interested.';
      }
      return 'The rent for "${listing.title}" in ${listing.town} is $priceLabel. '
          'Utilities are usually separate unless we agree otherwise. '
          'A typical deposit is about one month’s rent — happy to confirm exact terms.';
    }

    // Availability
    if (_matches(lower, const [
      'available',
      'vacant',
      'still free',
      'taken',
      'occupied',
      'gone',
      'open',
    ])) {
      return listing.isAvailable
          ? 'Yes — "${listing.title}" in ${listing.town} is still available '
              '($purpose, $priceLabel). I can hold a viewing for you this week.'
          : 'Thanks for asking — "${listing.title}" is currently marked unavailable. '
              'I can notify you if a similar place opens up in ${listing.town}.';
    }

    // Viewing / visit
    if (_matches(lower, const [
      'visit',
      'view',
      'see the',
      'tour',
      'come see',
      'inspection',
      'when can i',
      'schedule',
      'appoint',
    ])) {
      return 'Yes, you can view "${listing.title}" in ${listing.town}. '
          'Weekdays 10am–4pm usually work well. Tell me a day that suits you '
          '${listing.contactPhone.trim().isNotEmpty ? "or call/WhatsApp ${listing.contactPhone}" : "and I will confirm"}.';
    }

    // Location / address / area
    if (_matches(lower, const [
      'where',
      'location',
      'address',
      'area',
      'suburb',
      'neighbourhood',
      'neighborhood',
      'which town',
      'directions',
    ])) {
      final address = listing.streetAddress.trim().isEmpty
          ? listing.town
          : '${listing.streetAddress}, ${listing.town}';
      return '"${listing.title}" is in $address, ${listing.country}. '
          'It is listed $purpose at $priceLabel. I can share exact directions '
          'once we set a viewing time.';
    }

    // Bedrooms / size / rooms
    if (_matches(lower, const [
      'bedroom',
      'bed ',
      'beds',
      'room',
      'how big',
      'size',
      'bathroom',
      'lounge',
    ])) {
      return beds > 0
          ? '"${listing.title}" has about $beds bedroom(s). '
              'Amenities include $amenities. It is $purpose at $priceLabel in ${listing.town}.'
          : '"${listing.title}" is a ${listing.propertyTypeLabel.toLowerCase()} '
              'in ${listing.town}. Amenities include $amenities. '
              'Ask if you need exact room measurements.';
    }

    // Amenities / features / wifi / solar / water
    if (_matches(lower, const [
      'amenit',
      'feature',
      'wifi',
      'wi-fi',
      'internet',
      'solar',
      'borehole',
      'water',
      'parking',
      'garage',
      'garden',
      'furnished',
      'inverter',
      'generator',
      'security',
      'include',
    ])) {
      return 'For "${listing.title}", the listed amenities are: $amenities. '
          '${_mentionsUtility(lower, listing)}'
          'It is $purpose at $priceLabel in ${listing.town}. '
          'Anything specific you want confirmed?';
    }

    // Load shedding / power
    if (_matches(lower, const [
      'load',
      'shedding',
      'power',
      'electric',
      'zesa',
      'blackout',
    ])) {
      final hasBackup = listing.amenities.any(
        (a) =>
            a.toLowerCase().contains('solar') ||
            a.toLowerCase().contains('inverter') ||
            a.toLowerCase().contains('generator'),
      );
      return hasBackup
          ? 'Good question — this listing includes power-backup related amenities '
              '($amenities), which helps during load shedding at "${listing.title}" in ${listing.town}.'
          : 'Load shedding is common in ${listing.town}. This listing does not highlight '
              'solar/inverter in amenities ($amenities), so please confirm backup arrangements '
              'before you commit. Happy to discuss options on a viewing.';
    }

    // Pets
    if (_matches(lower, const ['pet', 'dog', 'cat', 'animal'])) {
      return 'Pets are considered case by case for "${listing.title}". '
          'A small extra deposit may apply. Let me know what pet you have '
          'and I will confirm before you view.';
    }

    // Deposit / lease / contract
    if (_matches(lower, const [
      'deposit',
      'lease',
      'contract',
      'agreement',
      'bond',
      'advance',
    ])) {
      return listing.isForSale
          ? 'For sales we discuss deposit/reservation terms after you view '
              '"${listing.title}". The asking price is $priceLabel.'
          : 'Usually we ask for about one month’s rent as deposit plus the first '
              'month in advance for "${listing.title}" ($priceLabel). '
              'I can confirm the exact amount when we arrange a viewing.';
    }

    // Contact / call / whatsapp
    if (_matches(lower, const [
      'phone',
      'call',
      'whatsapp',
      'number',
      'contact',
      'reach you',
    ])) {
      final phone = listing.contactPhone.trim();
      return phone.isEmpty
          ? 'You can keep messaging me here about "${listing.title}". '
              'Share a good time to talk and I will follow up.'
          : 'You can call or WhatsApp me on $phone about "${listing.title}" '
              'in ${listing.town}. I also reply here in chat.';
    }

    // Sale vs rent intent
    if (_matches(lower, const ['buy', 'purchase', 'for sale', 'selling'])) {
      return listing.isForSale
          ? 'Yes, "${listing.title}" is for sale at $priceLabel in ${listing.town}. '
              'I can arrange a viewing and share more sale terms.'
          : 'This listing is to let (rent) at $priceLabel, not for sale. '
              'If you are looking to buy in ${listing.town}, tell me your budget and I can advise.';
    }

    if (_matches(lower, const ['rent', 'to let', 'lease', 'tenant'])) {
      return listing.isForRent
          ? '"${listing.title}" is to let at $priceLabel in ${listing.town} and is $availability. '
              'I can help with viewing or application next steps.'
          : 'This one is listed for sale at $priceLabel. '
              'If you need a rental in ${listing.town}, say your budget and bedroom needs.';
    }

    // Thanks
    if (_matches(lower, const ['thank', 'thanks', 'appreciate'])) {
      return 'You are welcome! Happy to help with "${listing.title}" in ${listing.town}. '
          'Ask anytime about price, viewing, or amenities.';
    }

    // Default: answer against the actual listing instead of a vague filler.
    return 'Thanks for your message about "${listing.title}" in ${listing.town}. '
        'It is $purpose at $priceLabel and is $availability. '
        '${beds > 0 ? "About $beds bedroom(s). " : ""}'
        'Amenities: $amenities. '
        'Could you clarify what you need most — viewing time, deposit, location, or something else? '
        'I will answer specifically.';
  }

  static bool _matches(String lower, List<String> needles) {
    for (final n in needles) {
      if (lower.contains(n)) return true;
    }
    return false;
  }

  static String _mentionsUtility(String lower, ListingModel listing) {
    final joined = listing.amenities.map((a) => a.toLowerCase()).join(' ');
    if (lower.contains('wifi') || lower.contains('internet')) {
      return joined.contains('wifi') || joined.contains('internet')
          ? 'Wi‑Fi/internet is indicated in the amenities. '
          : 'Wi‑Fi is not clearly listed — I can confirm before viewing. ';
    }
    if (lower.contains('parking') || lower.contains('garage')) {
      return joined.contains('parking') || joined.contains('garage')
          ? 'Parking/garage is listed among the amenities. '
          : 'Parking is not clearly listed — ask on the viewing if you need a bay. ';
    }
    if (lower.contains('borehole') || lower.contains('water')) {
      return joined.contains('borehole') || joined.contains('water')
          ? 'Water/borehole is mentioned in the amenities. '
          : 'I can confirm the water situation when we speak. ';
    }
    return '';
  }
}
