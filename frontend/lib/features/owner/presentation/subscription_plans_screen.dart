import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zimstay_finder/data/remote/subscriptions_api_service.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';

class SubscriptionPlansScreen extends ConsumerStatefulWidget {
  const SubscriptionPlansScreen({super.key, this.highlightLimit = false});

  /// When true, show an upsell banner (hit listing limit).
  final bool highlightLimit;

  @override
  ConsumerState<SubscriptionPlansScreen> createState() =>
      _SubscriptionPlansScreenState();
}

class _SubscriptionPlansScreenState
    extends ConsumerState<SubscriptionPlansScreen> {
  final _api = SubscriptionsApiService();
  List<SubscriptionPlanInfo> _plans = [];
  SubscriptionStatus? _status;
  bool _loading = true;
  String? _busyPlanId;
  String? _error;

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
      final plans = await _api.fetchPlans();
      final status = await _api.fetchMySubscription(
        userId: user.id,
        ownerToken: user.token,
      );
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _status = status;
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

  Future<void> _selectPlan(SubscriptionPlanInfo plan) async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    if (plan.id == _status?.planId) return;

    if (plan.isFree) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Downgrade to Free?'),
          content: const Text(
            'You will keep existing listings but cannot add more beyond the Free limit.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Downgrade'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
      setState(() => _busyPlanId = plan.id);
      try {
        await _api.cancel(userId: user.id, ownerToken: user.token);
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Switched to Free plan')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not cancel: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _busyPlanId = null);
      }
      return;
    }

    setState(() => _busyPlanId = plan.id);
    try {
      final result = await _api.startCheckout(
        planId: plan.id,
        userId: user.id,
        ownerToken: user.token,
      );
      if (result.isDevBypass) {
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result.message ?? 'Plan activated (dev mode)',
              ),
            ),
          );
        }
        return;
      }
      final url = result.checkoutUrl;
      if (url == null) throw Exception('No checkout URL');
      final uri = Uri.parse(url);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Stripe Checkout')),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Complete payment in the browser, then pull to refresh'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Checkout failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyPlanId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Subscription plans'),
        actions: const [HomeIconButton()],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.highlightLimit)
                    Card(
                      color: theme.colorScheme.errorContainer,
                      child: const ListTile(
                        leading: Icon(Icons.lock_outline),
                        title: Text('Listing limit reached'),
                        subtitle: Text(
                          'Upgrade your plan to publish more properties.',
                        ),
                      ),
                    ),
                  if (_status != null) ...[
                    Text(
                      'Current: ${_status!.plan.name}',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      '${_status!.listingCount} / ${_status!.maxListings} listings used',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ..._plans.map((plan) {
                    final current = plan.id == _status?.planId;
                    final busy = _busyPlanId == plan.id;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  plan.name,
                                  style: theme.textTheme.titleLarge,
                                ),
                                if (current) ...[
                                  const SizedBox(width: 8),
                                  Chip(
                                    label: const Text('Current'),
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor:
                                        theme.colorScheme.primaryContainer,
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  plan.isFree
                                      ? 'Free'
                                      : '\$${plan.priceUsdMonthly.toStringAsFixed(0)}/mo',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(plan.description),
                            const SizedBox(height: 8),
                            Text('• Up to ${plan.maxListings} listings'),
                            Text(
                              '• Analytics: ${plan.analyticsAccess ? "Yes" : "No"}',
                            ),
                            Text(
                              '• Priority support: ${plan.prioritySupport ? "Yes" : "No"}',
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: current || busy
                                    ? null
                                    : () => _selectPlan(plan),
                                child: busy
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        plan.isFree
                                            ? (current
                                                ? 'Current plan'
                                                : 'Downgrade to Free')
                                            : (current
                                                ? 'Current plan'
                                                : 'Choose ${plan.name}'),
                                      ),
                              ),
                            ),
                          ],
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
