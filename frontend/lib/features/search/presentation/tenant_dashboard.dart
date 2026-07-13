import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/utils/listing_parser.dart';
import 'package:zimstay_finder/data/local/local_database.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/domain/models/search_filter.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';
import 'package:zimstay_finder/shared/widgets/listing_card.dart';

class TenantDashboard extends ConsumerStatefulWidget {
  const TenantDashboard({super.key});

  @override
  ConsumerState<TenantDashboard> createState() => _TenantDashboardState();
}

class _TenantDashboardState extends ConsumerState<TenantDashboard>
    with WidgetsBindingObserver {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  bool _loading = true;
  String? _error;
  List<ListingModel> _allListings = [];
  Timer? _autoSyncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Start with no filters so every property is visible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(searchFilterProvider.notifier).state = const SearchFilter();
      _reload();
    });
    // Keep tenant view in sync with owner edits (photo removals, etc.).
    _autoSyncTimer = Timer.periodic(
      const Duration(seconds: 12),
      (_) => _syncInBackground(silent: true),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoSyncTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncInBackground(silent: true));
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Only seed missing demo rows — never overwrite owner edits/photos.
      await LocalDatabase.instance.ensureDemoListings(force: false);
      // Prefer server snapshot so removed photos disappear immediately.
      try {
        await ref.read(listingRepositoryProvider).syncFromRemote();
      } catch (_) {}
      final all = await ref.read(listingRepositoryProvider).getListings();
      if (!mounted) return;
      setState(() {
        _allListings = all;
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

  Future<void> _syncInBackground({bool silent = false}) async {
    try {
      await ref.read(listingRepositoryProvider).syncFromRemote();
      final all = await ref.read(listingRepositoryProvider).getListings();
      if (!mounted) return;
      setState(() => _allListings = all);
    } catch (_) {
      if (!silent) {
        // Offline-first: keep whatever is already on screen.
      }
    }
  }

  List<ListingModel> _filtered(SearchFilter filter) {
    return _allListings.where(filter.matches).toList();
  }

  void _onSearchChanged(String raw) {
    final trimmed = raw.trim();
    final current = ref.read(searchFilterProvider);

    if (trimmed.isEmpty) {
      // Empty search box => show ALL properties to let or for sale.
      ref.read(searchFilterProvider.notifier).state = current.copyWith(
        query: '',
        town: 'All',
      );
      setState(() {});
      return;
    }

    // Only lock onto a specific town when the input is a genuine, complete
    // match (e.g. "Masvingo"). Partial input like "ma" while still typing
    // must NOT snap to an unrelated town (e.g. "Marondera") just because it
    // happens to share a prefix — that hid real results before.
    final exactTown = TownSearchResolver.knownTowns.firstWhere(
      (t) => t.toLowerCase() == trimmed.toLowerCase(),
      orElse: () => '',
    );

    if (exactTown.isNotEmpty) {
      ref.read(searchFilterProvider.notifier).state = current.copyWith(
        query: '',
        town: exactTown,
      );
    } else {
      // Free-text search: matches title/description/town/address as
      // substrings, so partial typing narrows down gracefully instead of
      // jumping to a wrong town with zero results.
      ref.read(searchFilterProvider.notifier).state = current.copyWith(
        query: trimmed,
        town: 'All',
      );
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(searchFilterProvider);
    final currency = ref.watch(currencyProvider);
    final zwgRate = ref.watch(zwgRateProvider).valueOrNull ?? 13.5;
    final results = _filtered(filter);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Homes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload properties',
            onPressed: _reload,
          ),
          const HomeIconButton(),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _reload,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _reload,
                  // ONE scroll view for search + all property cards
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(
                                controller: _searchController,
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  hintText:
                                      'Search by city/town (leave empty for all)',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _searchController.text.isEmpty
                                      ? null
                                      : IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: () {
                                            _searchController.clear();
                                            _onSearchChanged('');
                                          },
                                        ),
                                  border: const OutlineInputBorder(),
                                ),
                                onChanged: _onSearchChanged,
                                onSubmitted: _onSearchChanged,
                              ),
                              const SizedBox(height: 10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    FilterChip(
                                      label: const Text('All types'),
                                      selected: filter.listingPurpose == null,
                                      onSelected: (_) {
                                        ref
                                            .read(searchFilterProvider.notifier)
                                            .state = filter.copyWith(
                                          clearListingPurpose: true,
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    FilterChip(
                                      label: const Text('To Let'),
                                      selected: filter.listingPurpose ==
                                          ListingPurpose.rent,
                                      onSelected: (_) {
                                        ref
                                            .read(searchFilterProvider.notifier)
                                            .state = filter.copyWith(
                                          listingPurpose: ListingPurpose.rent,
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    FilterChip(
                                      label: const Text('For Sale'),
                                      selected: filter.listingPurpose ==
                                          ListingPurpose.sale,
                                      onSelected: (_) {
                                        ref
                                            .read(searchFilterProvider.notifier)
                                            .state = filter.copyWith(
                                          listingPurpose: ListingPurpose.sale,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Properties Available',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                filter.town == 'All'
                                    ? '${results.length} properties to let or for sale'
                                    : '${results.length} properties in ${filter.town}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Scroll down to see all listings',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (results.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.home_work_outlined, size: 56),
                                  const SizedBox(height: 12),
                                  Text(
                                    filter.town == 'All'
                                        ? 'No properties available yet'
                                        : 'No properties in ${filter.town}',
                                    textAlign: TextAlign.center,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      _onSearchChanged('');
                                      _reload();
                                    },
                                    child: const Text('Show all properties'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final listing = results[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: ListingCard(
                                    listing: listing,
                                    currency: currency,
                                    zwgRate: zwgRate,
                                    onTap: () => context
                                        .push('/listing/${listing.id}'),
                                  ),
                                );
                              },
                              childCount: results.length,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
