import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/features/owner/presentation/add_listing_screen.dart';
import 'package:zimstay_finder/features/owner/presentation/complete_deal_sheet.dart';
import 'package:zimstay_finder/features/owner/presentation/connect_payouts_screen.dart';
import 'package:zimstay_finder/features/owner/presentation/feature_listing_sheet.dart';
import 'package:zimstay_finder/features/owner/presentation/subscription_plans_screen.dart';
import 'package:zimstay_finder/features/owner/presentation/transaction_history_screen.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';
import 'package:zimstay_finder/shared/widgets/listing_card.dart';
import 'package:zimstay_finder/shared/widgets/listing_shimmer.dart';

class OwnerDashboard extends ConsumerStatefulWidget {
  const OwnerDashboard({super.key});

  @override
  ConsumerState<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends ConsumerState<OwnerDashboard> {
  Key _listKey = UniqueKey();

  void _refresh() => setState(() => _listKey = UniqueKey());

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return const SizedBox();

    return FutureBuilder(
      key: _listKey,
      future: ref.read(listingRepositoryProvider).getListings(),
      builder: (context, snapshot) {
        final all = snapshot.data ?? [];
        final mine = all.where((l) => l.ownerId == user.id).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('My Listings'),
            actions: [
              const HomeIconButton(),
              IconButton(
                icon: const Icon(Icons.account_balance_wallet_outlined),
                tooltip: 'Payouts (Stripe Connect)',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ConnectPayoutsScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.receipt_long_outlined),
                tooltip: 'Deal history',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TransactionHistoryScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.workspace_premium_outlined),
                tooltip: 'Subscription plans',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SubscriptionPlansScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.add_home),
                tooltip: 'Add property to let or sale',
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddListingScreen()),
                  );
                  _refresh();
                },
              ),
            ],
          ),
          body: snapshot.connectionState == ConnectionState.waiting
              ? const ListingListShimmer()
              : mine.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('No listings yet'),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AddListingScreen(),
                                ),
                              );
                              _refresh();
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Add your first listing'),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        _refresh();
                      },
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: mine.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final listing = mine[i];
                          return Column(
                            children: [
                              ListingCard(
                                listing: listing,
                                onTap: () => context.push('/listing/${listing.id}'),
                              ),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: () async {
                                      if (listing.isAvailable) {
                                        final ok =
                                            await showModalBottomSheet<bool>(
                                          context: context,
                                          isScrollControlled: true,
                                          showDragHandle: true,
                                          builder: (_) => CompleteDealSheet(
                                            listing: listing,
                                          ),
                                        );
                                        if (ok == true) _refresh();
                                      } else {
                                        await ref
                                            .read(listingRepositoryProvider)
                                            .toggleAvailability(listing.id);
                                        _refresh();
                                      }
                                    },
                                    icon: Icon(
                                      listing.isAvailable
                                          ? Icons.check_circle
                                          : Icons.cancel,
                                    ),
                                    label: Text(
                                      listing.isAvailable
                                          ? (listing.isForRent
                                              ? 'Mark rented'
                                              : 'Mark sold')
                                          : 'Mark available',
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () async {
                                      final ok = await showModalBottomSheet<bool>(
                                        context: context,
                                        isScrollControlled: true,
                                        showDragHandle: true,
                                        builder: (_) => FeatureListingSheet(
                                          listing: listing,
                                        ),
                                      );
                                      if (ok == true) _refresh();
                                    },
                                    icon: Icon(
                                      listing.isActivelyFeatured
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: Colors.amber.shade800,
                                    ),
                                    label: Text(
                                      listing.isActivelyFeatured
                                          ? 'Extend feature'
                                          : 'Feature',
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined),
                                    tooltip: 'Edit listing',
                                    onPressed: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => AddListingScreen(
                                            existingListing: listing,
                                          ),
                                        ),
                                      );
                                      _refresh();
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    tooltip: 'Delete listing',
                                    onPressed: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (_) => AlertDialog(
                                          title: const Text('Delete listing?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, false),
                                              child: const Text('Cancel'),
                                            ),
                                            FilledButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, true),
                                              child: const Text('Delete'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirm == true) {
                                        await ref
                                            .read(listingRepositoryProvider)
                                            .deleteListing(listing.id);
                                        _refresh();
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddListingScreen()),
              );
              _refresh();
            },
            icon: const Icon(Icons.add),
            label: const Text('Add property'),
          ),
        );
      },
    );
  }
}
