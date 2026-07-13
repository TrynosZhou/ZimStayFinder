import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zimstay_finder/data/remote/connect_api_service.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';

class ConnectPayoutsScreen extends ConsumerStatefulWidget {
  const ConnectPayoutsScreen({super.key});

  @override
  ConsumerState<ConnectPayoutsScreen> createState() =>
      _ConnectPayoutsScreenState();
}

class _ConnectPayoutsScreenState extends ConsumerState<ConnectPayoutsScreen> {
  final _api = ConnectApiService();
  ConnectStatus? _status;
  bool _loading = true;
  bool _busy = false;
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
      final status = await _api.fetchStatus(
        userId: user.id,
        ownerToken: user.token,
      );
      if (!mounted) return;
      setState(() {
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

  Future<void> _onboard() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      final result = await _api.startOnboarding(
        userId: user.id,
        ownerToken: user.token,
      );
      if (result.isDevBypass) {
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Dev mode: payouts connected without Stripe keys',
              ),
            ),
          );
        }
        return;
      }
      final url = result.onboardingUrl;
      if (url == null) throw Exception('No onboarding URL');
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Stripe onboarding')),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Finish Stripe onboarding in the browser, then pull to refresh',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Onboarding failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openDashboard() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      final url = await _api.dashboardLink(
        userId: user.id,
        ownerToken: user.token,
      );
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnect() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Disconnect Stripe?'),
        content: const Text(
          'You will no longer receive destination charges. Local deal bookkeeping still works.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _busy = true);
    try {
      await _api.disconnect(userId: user.id, ownerToken: user.token);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = _status;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payouts'),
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
                    'Stripe Connect',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Connect your Stripe account to receive deal payments. '
                    'ZimStay collects the platform commission automatically.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                  if (s != null) ...[
                    _StatusRow('Mode', s.configured ? 'Stripe live/test' : 'Dev bypass'),
                    _StatusRow('Account', s.accountId ?? 'Not connected'),
                    _StatusRow('Details submitted', s.detailsSubmitted ? 'Yes' : 'No'),
                    _StatusRow('Charges enabled', s.chargesEnabled ? 'Yes' : 'No'),
                    _StatusRow('Payouts enabled', s.payoutsEnabled ? 'Yes' : 'No'),
                    _StatusRow(
                      'Ready for splits',
                      s.onboarded ? 'Yes' : 'No',
                    ),
                    const SizedBox(height: 20),
                    if (!s.onboarded)
                      FilledButton.icon(
                        onPressed: _busy ? null : _onboard,
                        icon: const Icon(Icons.link),
                        label: Text(
                          s.accountId == null
                              ? 'Connect with Stripe'
                              : 'Continue onboarding',
                        ),
                      )
                    else ...[
                      FilledButton.icon(
                        onPressed: _busy ? null : _openDashboard,
                        icon: const Icon(Icons.dashboard_outlined),
                        label: const Text('Open Stripe Express Dashboard'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _busy ? null : _disconnect,
                        child: const Text('Disconnect'),
                      ),
                    ],
                    if (_busy) ...[
                      const SizedBox(height: 16),
                      const Center(child: CircularProgressIndicator()),
                    ],
                  ],
                ],
              ),
            ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: Theme.of(context).textTheme.labelLarge),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
