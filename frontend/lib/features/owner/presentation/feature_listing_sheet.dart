import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zimstay_finder/data/remote/payments_api_service.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';

/// Owner flow: pick a featured package and pay via Stripe Checkout (or dev bypass).
class FeatureListingSheet extends ConsumerStatefulWidget {
  const FeatureListingSheet({super.key, required this.listing});

  final ListingModel listing;

  @override
  ConsumerState<FeatureListingSheet> createState() =>
      _FeatureListingSheetState();
}

class _FeatureListingSheetState extends ConsumerState<FeatureListingSheet> {
  final _api = PaymentsApiService();
  List<FeaturedPackage> _packages = [];
  String? _selectedId;
  bool _loading = true;
  bool _paying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final packs = await _api.fetchFeaturedPackages();
      if (!mounted) return;
      setState(() {
        _packages = packs;
        _selectedId = packs.isNotEmpty ? packs.first.id : null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _pay() async {
    final packageId = _selectedId;
    if (packageId == null) return;
    setState(() => _paying = true);
    try {
      final user = ref.read(authStateProvider).valueOrNull;
      final result = await _api.startFeaturedCheckout(
        listingId: widget.listing.id,
        packageId: packageId,
        ownerToken: user?.token,
      );

      if (result.isDevBypass && result.listing != null) {
        await ref.read(listingRepositoryProvider).updateListingLocalOnly(
              result.listing!,
            );
        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result.message ?? 'Listing featured (dev mode)',
              ),
            ),
          );
        }
        return;
      }

      final url = result.checkoutUrl;
      if (url == null || url.isEmpty) {
        throw Exception('No checkout URL returned');
      }
      final uri = Uri.parse(url);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) throw Exception('Could not open Stripe Checkout');

      if (mounted) {
        Navigator.pop(context, false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Complete payment in the browser, then pull to refresh listings.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _paying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start checkout: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).viewPadding.bottom +
            16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Feature this listing',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Featured listings appear at the top of search results. '
            '"${widget.listing.title}"',
          ),
          if (widget.listing.isActivelyFeatured) ...[
            const SizedBox(height: 8),
            Text(
              'Already featured until ${widget.listing.featuredUntil}',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ],
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))
          else
            ..._packages.map(
              (p) => RadioListTile<String>(
                value: p.id,
                groupValue: _selectedId,
                onChanged: _paying
                    ? null
                    : (v) => setState(() => _selectedId = v),
                title: Text(p.label),
                subtitle: Text('${p.days} days · \$${p.amountUsd.toStringAsFixed(2)}'),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _paying || _selectedId == null ? null : _pay,
            icon: _paying
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.star),
            label: Text(_paying ? 'Starting checkout…' : 'Continue to payment'),
          ),
        ],
      ),
    );
  }
}
