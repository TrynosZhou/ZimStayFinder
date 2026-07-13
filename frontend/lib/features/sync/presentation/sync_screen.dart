import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zimstay_finder/core/config/env_config.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/extensions/extensions.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';

class SyncScreen extends ConsumerStatefulWidget {
  const SyncScreen({super.key});

  @override
  ConsumerState<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends ConsumerState<SyncScreen> {
  final _urlController = TextEditingController();
  final _tokenController = TextEditingController();
  String _lastSync = 'Never';

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _urlController.text = prefs.getString('rest_api_url') ??
          EnvConfig.restApiUrl;
      _tokenController.text =
          prefs.getString('rest_api_key') ?? EnvConfig.restApiKey;
      _lastSync = prefs.getString('last_sync') ?? 'Never';
    });
  }

  Future<void> _saveAndSync() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('rest_api_url', _urlController.text.trim());
    await prefs.setString('rest_api_key', _tokenController.text.trim());

    ref.read(syncStatusProvider.notifier).state = SyncStatus.syncing;
    try {
      await ref.read(listingRepositoryProvider).syncFromRemote();
      final now = DateTime.now().formatted;
      await prefs.setString('last_sync', now);
      ref.read(syncStatusProvider.notifier).state = SyncStatus.success;
      ref.invalidate(listingsProvider);
      setState(() => _lastSync = now);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sync completed')),
        );
      }
    } catch (_) {
      ref.read(syncStatusProvider.notifier).state = SyncStatus.error;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sync failed — using local data')),
        );
      }
    } finally {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          ref.read(syncStatusProvider.notifier).state = SyncStatus.idle;
        }
      });
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(syncStatusProvider);

    IconData statusIcon;
    Color statusColor;
    String statusText;
    switch (status) {
      case SyncStatus.syncing:
        statusIcon = Icons.sync;
        statusColor = Colors.orange;
        statusText = 'Syncing...';
      case SyncStatus.success:
        statusIcon = Icons.check_circle;
        statusColor = Colors.green;
        statusText = 'Last sync successful';
      case SyncStatus.error:
        statusIcon = Icons.error;
        statusColor = Colors.red;
        statusText = 'Sync error';
      case SyncStatus.idle:
        statusIcon = Icons.cloud_queue;
        statusColor = Colors.grey;
        statusText = 'Ready to sync';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cloud Sync'),
        actions: const [HomeIconButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(statusIcon, color: statusColor),
              title: Text(statusText),
              subtitle: Text('Last sync: $_lastSync'),
              trailing: status == SyncStatus.syncing
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          Text('TypeORM + PostgreSQL API',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            'Start the backend: cd server && docker compose up -d && npm run dev\n'
            'Default URL: http://localhost:3000/api\n'
            'API key: zimstay_dev_api_key',
          ),
          const SizedBox(height: 24),
          Text('REST API configuration',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _urlController,
            decoration: const InputDecoration(
              labelText: 'API URL',
              hintText: 'http://localhost:3000/api',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tokenController,
            decoration: const InputDecoration(
              labelText: 'API Key / Bearer token',
            ),
            obscureText: true,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: status == SyncStatus.syncing ? null : _saveAndSync,
            icon: const Icon(Icons.cloud_sync),
            label: const Text('Save & sync now'),
          ),
          const SizedBox(height: 24),
          Text('PostgreSQL backend',
              style: Theme.of(context).textTheme.titleMedium),
          ListTile(
            leading: Icon(
              EnvConfig.usesPostgres ? Icons.storage : Icons.warning,
              color: EnvConfig.usesPostgres ? Colors.green : Colors.orange,
            ),
            title: Text(
              EnvConfig.usesPostgres
                  ? 'PostgreSQL API configured'
                  : 'PostgreSQL API not configured',
            ),
            subtitle: Text(
              EnvConfig.usesPostgres
                  ? 'Auth and listings sync through TypeORM + PostgreSQL'
                  : 'Set REST_API_URL in .env and run: cd server && npm run dev',
            ),
          ),
          const SizedBox(height: 16),
          Text('Offline mode', style: Theme.of(context).textTheme.titleMedium),
          const Text(
            'Local SQLite caches data for offline browsing. '
            'Login and account data are stored in PostgreSQL via the REST API.',
          ),
        ],
      ),
    );
  }
}
