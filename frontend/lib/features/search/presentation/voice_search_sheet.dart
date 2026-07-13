import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/utils/listing_parser.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class VoiceSearchSheet extends ConsumerStatefulWidget {
  const VoiceSearchSheet({super.key});

  @override
  ConsumerState<VoiceSearchSheet> createState() => _VoiceSearchSheetState();
}

class _VoiceSearchSheetState extends ConsumerState<VoiceSearchSheet> {
  final _speech = stt.SpeechToText();
  bool _listening = false;
  String _text = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    final available = await _speech.initialize(
      onError: (e) => setState(() => _error = e.errorMsg),
    );
    if (!available && mounted) {
      setState(() => _error = 'Speech recognition unavailable');
    }
  }

  Future<void> _listen() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      _applySearch();
      return;
    }
    setState(() {
      _listening = true;
      _text = '';
      _error = null;
    });
    await _speech.listen(
      onResult: (result) => setState(() => _text = result.recognizedWords),
    );
  }

  void _applySearch() {
    if (_text.isEmpty) return;
    final parsed = VoiceSearchParser.parse(_text);
    final current = ref.read(searchFilterProvider);
    ref.read(searchFilterProvider.notifier).state = current.copyWith(
          query: parsed['query'] as String? ?? _text,
          town: parsed['town'] as String? ?? current.town,
          maxPrice: parsed['maxPrice'] as double? ?? current.maxPrice,
          bedrooms: parsed['bedrooms'] as int? ?? current.bedrooms,
          propertyType: parsed['propertyType'] != null
              ? PropertyTypeX.fromString(parsed['propertyType'] as String)
              : current.propertyType,
        );
    ref.read(listingRepositoryProvider).addRecentSearch(_text);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Voice search', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Try: "3-bedroom houses in Harare under 500 dollars"',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          if (_error != null)
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (_text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(_text, style: Theme.of(context).textTheme.bodyLarge),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _error != null ? null : _listen,
            icon: Icon(_listening ? Icons.stop : Icons.mic),
            label: Text(_listening ? 'Stop' : 'Start listening'),
          ),
        ],
      ),
    );
  }
}
