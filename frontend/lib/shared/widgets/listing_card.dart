import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zimstay_finder/core/extensions/extensions.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/shared/widgets/property_contact_row.dart';
import 'package:zimstay_finder/shared/widgets/property_photo.dart';

class ListingCard extends ConsumerWidget {
  const ListingCard({
    super.key,
    required this.listing,
    required this.onTap,
    this.currency = 'USD',
    this.zwgRate = 13.5,
  });

  final ListingModel listing;
  final VoidCallback onTap;
  final String currency;
  final double zwgRate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final price = currency == 'ZWG' ? listing.price * zwgRate : listing.price;
    final priceSuffix = listing.isForRent ? '/mo' : '';
    final photos = listing.viewableImageUrls;

    return Semantics(
      label:
          '${listing.title}, ${listing.town}, ${listing.purposeLabel}, ${price.toCurrency(currency)}',
      button: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  if (photos.isNotEmpty)
                    PropertyPhoto(url: photos.first)
                  else
                    AspectRatio(
                      aspectRatio: 16 / 10,
                      child: ColoredBox(
                        color: Colors.grey.shade300,
                        child: const Center(child: Icon(Icons.home, size: 48)),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Chip(
                      label: Text(listing.purposeLabel),
                      backgroundColor: listing.isForRent
                          ? Colors.green.shade100
                          : Colors.blue.shade100,
                    ),
                  ),
                  if (listing.isActivelyFeatured)
                    Positioned(
                      top: 8,
                      left: 100,
                      child: Chip(
                        avatar: const Icon(Icons.star, size: 16),
                        label: const Text('Featured'),
                        backgroundColor: Colors.amber.shade200,
                      ),
                    ),
                  if (!listing.isAvailable)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Chip(
                        label: Text(
                          listing.isForRent ? 'Rented' : 'Sold',
                        ),
                        backgroundColor: Colors.red.shade100,
                      ),
                    ),
                  if (user != null && user.isTenant)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: _FavoriteButton(
                        tenantId: user.id,
                        listingId: listing.id,
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.title,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${listing.town}, ${listing.country}',
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${price.toCurrency(currency)}$priceSuffix',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(
                            listing.purposeLabel,
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: listing.isForRent
                              ? Colors.green.shade50
                              : Colors.blue.shade50,
                        ),
                        const Spacer(),
                        Icon(Icons.bed, size: 16, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text('${listing.bedrooms}'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    PropertyContactRow(
                      phone: listing.contactPhone,
                      compact: true,
                      listingTitle: listing.title,
                      town: listing.town,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteButton extends ConsumerStatefulWidget {
  const _FavoriteButton({required this.tenantId, required this.listingId});

  final String tenantId;
  final String listingId;

  @override
  ConsumerState<_FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends ConsumerState<_FavoriteButton> {
  bool? _isFavorite;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fav = await ref
        .read(listingRepositoryProvider)
        .isFavorite(widget.tenantId, widget.listingId);
    if (mounted) setState(() => _isFavorite = fav);
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        (_isFavorite ?? false) ? Icons.favorite : Icons.favorite_border,
        color: (_isFavorite ?? false) ? Colors.red : Colors.white,
      ),
      style: IconButton.styleFrom(
        backgroundColor: Colors.black38,
      ),
      tooltip: 'Toggle favorite',
      onPressed: () async {
        await ref
            .read(listingRepositoryProvider)
            .toggleFavorite(widget.tenantId, widget.listingId);
        setState(() => _isFavorite = !(_isFavorite ?? false));
      },
    );
  }
}
