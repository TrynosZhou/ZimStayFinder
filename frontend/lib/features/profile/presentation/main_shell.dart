import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/features/owner/presentation/owner_dashboard.dart';
import 'package:zimstay_finder/features/profile/presentation/profile_screen.dart';
import 'package:zimstay_finder/features/profile/presentation/shell_tab_provider.dart';
import 'package:zimstay_finder/features/search/presentation/tenant_dashboard.dart';
import 'package:zimstay_finder/features/sync/presentation/sync_screen.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return const SizedBox.shrink();

    final index = ref.watch(shellTabIndexProvider).clamp(0, 2);

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          user.isOwner ? const OwnerDashboard() : const TenantDashboard(),
          const SyncScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          ref.read(shellTabIndexProvider.notifier).state = i;
          if (i == 2) refreshProfileInbox(ref);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.cloud_sync_outlined),
            selectedIcon: Icon(Icons.cloud_sync),
            label: 'Sync',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
