import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zimstay_finder/data/remote/connect_api_service.dart';
import 'package:zimstay_finder/data/remote/transactions_api_service.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/features/owner/presentation/connect_payouts_screen.dart';

/// Bottom sheet: record a rent/sale deal + complete / Stripe Connect checkout.
class CompleteDealSheet extends ConsumerStatefulWidget {
  const CompleteDealSheet({super.key, required this.listing});

  final ListingModel listing;

  @override
  ConsumerState<CompleteDealSheet> createState() => _CompleteDealSheetState();
}

class _CompleteDealSheetState extends ConsumerState<CompleteDealSheet> {
  final _api = TransactionsApiService();
  final _connectApi = ConnectApiService();
  final _amountController = TextEditingController();
  double _rate = 5;
  bool _loading = true;
  bool _submitting = false;
  bool _completeNow = true;
  bool _collectViaStripe = false;
  bool _connectReady = false;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.listing.price.toStringAsFixed(
      widget.listing.price.truncateToDouble() == widget.listing.price ? 0 : 2,
    );
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final user = ref.read(authStateProvider).valueOrNull;
    try {
      final rate = await _api.fetchCommissionRate();
      var ready = false;
      if (user != null) {
        final status = await _connectApi.fetchStatus(
          userId: user.id,
          ownerToken: user.token,
        );
        ready = status.onboarded ||
            (status.mode == 'dev_bypass' && status.accountId != null);
      }
      if (mounted) {
        setState(() {
          _rate = rate;
          _connectReady = ready;
          _collectViaStripe = ready;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid deal amount')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      var tx = await _api.initiate(
        listingId: widget.listing.id,
        amount: amount,
        ownerId: user.id,
        ownerToken: user.token,
        dealType: widget.listing.isForRent ? 'rent' : 'sale',
      );

      if (_completeNow && _collectViaStripe && _connectReady) {
        final checkout = await _connectApi.createDealCheckout(
          transactionId: tx.id,
          ownerToken: user.token,
        );
        if (checkout.mode == 'dev_bypass') {
          await ref.read(listingRepositoryProvider).updateListingLocalOnly(
                widget.listing.copyWith(isAvailable: false),
              );
          if (!mounted) return;
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Deal completed (dev Connect) — fee \$${tx.commissionAmount.toStringAsFixed(2)}',
              ),
            ),
          );
          return;
        }
        final url = checkout.checkoutUrl;
        if (url != null) {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        }
        if (!mounted) return;
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Open Stripe Checkout to collect payment (fee split automatically)',
            ),
          ),
        );
        return;
      }

      if (_completeNow) {
        tx = await _api.complete(
          transactionId: tx.id,
          ownerToken: user.token,
        );
        await ref.read(listingRepositoryProvider).updateListingLocalOnly(
              widget.listing.copyWith(isAvailable: false),
            );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _completeNow
                ? 'Deal completed — \$${tx.commissionAmount.toStringAsFixed(2)} platform fee'
                : 'Pending deal recorded',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final feePreview = (double.tryParse(_amountController.text.trim()) ?? 0) *
        _rate /
        100;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Record ${widget.listing.isForRent ? "rental" : "sale"}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            widget.listing.title,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          if (_loading)
            const LinearProgressIndicator()
          else
            Text('Platform commission: ${_rate.toStringAsFixed(0)}%'),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Deal amount (USD)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Text('Estimated fee: \$${feePreview.toStringAsFixed(2)}'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Complete now & mark unavailable'),
            value: _completeNow,
            onChanged: _submitting
                ? null
                : (v) => setState(() => _completeNow = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Collect via Stripe Connect'),
            subtitle: Text(
              _connectReady
                  ? 'Buyer pays; platform fee split automatically'
                  : 'Connect payouts first to enable live splits',
            ),
            value: _collectViaStripe && _connectReady,
            onChanged: !_completeNow || !_connectReady || _submitting
                ? null
                : (v) => setState(() => _collectViaStripe = v),
          ),
          if (!_connectReady)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ConnectPayoutsScreen(),
                  ),
                );
              },
              child: const Text('Set up payouts'),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _completeNow && _collectViaStripe && _connectReady
                        ? 'Create payment link'
                        : (_completeNow ? 'Complete deal' : 'Save as pending'),
                  ),
          ),
        ],
      ),
    );
  }
}
