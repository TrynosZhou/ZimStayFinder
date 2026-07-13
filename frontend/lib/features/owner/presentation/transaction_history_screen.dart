import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zimstay_finder/data/remote/transactions_api_service.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  ConsumerState<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends ConsumerState<TransactionHistoryScreen> {
  final _api = TransactionsApiService();
  List<DealTransactionModel> _items = [];
  double _commissionPercent = 5;
  bool _loading = true;
  String? _error;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rate = await _api.fetchCommissionRate();
      final items = await _api.fetchMine(
        ownerId: user.id,
        ownerToken: user.token,
      );
      if (!mounted) return;
      setState(() {
        _commissionPercent = rate;
        _items = items;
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

  Future<void> _complete(DealTransactionModel tx) async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    setState(() => _busyId = tx.id);
    try {
      await _api.complete(
        transactionId: tx.id,
        ownerToken: user.token,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Deal completed — ${_commissionPercent.toStringAsFixed(0)}% platform fee recorded',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not complete: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completed = _items.where((t) => t.status == 'completed');
    final earned = completed.fold<double>(0, (s, t) => s + t.amount);
    final fees = completed.fold<double>(0, (s, t) => s + t.commissionAmount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Deal history'),
        actions: const [HomeIconButton()],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Platform commission: ${_commissionPercent.toStringAsFixed(0)}%',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _StatChip(
                          label: 'Gross completed',
                          value: '\$${earned.toStringAsFixed(0)}',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatChip(
                          label: 'Fees',
                          value: '\$${fees.toStringAsFixed(0)}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                  if (_items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: Center(
                        child: Text(
                          'No deals yet.\nMark a listing as rented/sold from My Listings.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ..._items.map((tx) {
                    final busy = _busyId == tx.id;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(tx.listingTitle.isEmpty
                            ? tx.listingId
                            : tx.listingTitle),
                        subtitle: Text(
                          '${tx.dealType.toUpperCase()} · ${tx.status}\n'
                          '\$${tx.amount.toStringAsFixed(0)} · '
                          'fee \$${tx.commissionAmount.toStringAsFixed(2)} '
                          '(${tx.commissionPercent.toStringAsFixed(0)}%)',
                        ),
                        isThreeLine: true,
                        trailing: tx.status == 'pending'
                            ? TextButton(
                                onPressed: busy ? null : () => _complete(tx),
                                child: busy
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Complete'),
                              )
                            : Chip(
                                label: Text(tx.status),
                                visualDensity: VisualDensity.compact,
                              ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }
}
