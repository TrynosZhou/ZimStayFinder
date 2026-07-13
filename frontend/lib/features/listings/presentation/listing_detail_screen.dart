import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zimstay_finder/core/config/providers.dart';
import 'package:zimstay_finder/core/extensions/extensions.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/features/chat/presentation/chat_sheet.dart';
import 'package:zimstay_finder/features/inquiries/presentation/inquiry_sheet.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/features/listings/presentation/panorama_viewer_widget.dart';
import 'package:zimstay_finder/shared/utils/phone_launcher.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';
import 'package:zimstay_finder/shared/widgets/property_contact_row.dart';
import 'package:zimstay_finder/shared/widgets/whatsapp_icon.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  const ListingDetailScreen({super.key, required this.listingId});

  final String listingId;

  @override
  ConsumerState<ListingDetailScreen> createState() =>
      _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  String? _aiSummary;
  bool _loadingSummary = false;

  Future<void> _loadSummary(ListingModel listing) async {
    setState(() => _loadingSummary = true);
    final gemini = ref.read(geminiServiceProvider);
    final summary = await gemini.generateCatchySummary(
      title: listing.title,
      town: listing.town,
      price: listing.price,
      amenities: listing.amenities,
    );
    if (mounted) setState(() {
      _aiSummary = summary;
      _loadingSummary = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currency = ref.watch(currencyProvider);
    final zwgRate = ref.watch(zwgRateProvider).valueOrNull ?? 13.5;

    return FutureBuilder<ListingModel?>(
      future: ref.read(listingRepositoryProvider).getListing(widget.listingId),
      builder: (context, listingSnap) {
        if (listingSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final listing = listingSnap.data;
        if (listing == null) {
          return const Scaffold(
            body: Center(child: Text('Listing not found')),
          );
        }

        final price = currency == 'ZWG' ? listing.price * zwgRate : listing.price;
        final priceLabel = listing.isForRent
            ? '${price.toCurrency(currency)}/month'
            : price.toCurrency(currency);

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 320,
                pinned: true,
                actions: [
                  const HomeIconButton(),
                  if (listing.hasPanorama)
                    IconButton(
                      icon: const Icon(Icons.threesixty),
                      tooltip: '360° tour',
                      onPressed: () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => DraggableScrollableSheet(
                          expand: false,
                          initialChildSize: 0.6,
                          builder: (_, __) => Padding(
                            padding: const EdgeInsets.all(16),
                            child: PanoramaViewerWidget(
                              imageUrl: listing.panoramaUrl,
                              height: 320,
                            ),
                          ),
                        ),
                      ),
                    ),
                  IconButton(
                    icon: const Icon(Icons.share),
                    tooltip: 'Share',
                    onPressed: () => Share.share(
                      '${listing.title} — ${listing.town} (${listing.purposeLabel})\n'
                      '$priceLabel\n'
                      'Contact: ${listing.contactPhone}\n'
                      '${listing.fullAddress}',
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  background: listing.viewableImageUrls.isNotEmpty
                      ? PageView.builder(
                          itemCount: listing.viewableImageUrls.length,
                          itemBuilder: (_, i) => CachedNetworkImage(
                            imageUrl: listing.viewableImageUrls[i],
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            filterQuality: FilterQuality.medium,
                            memCacheWidth:
                                (MediaQuery.sizeOf(context).width *
                                        MediaQuery.devicePixelRatioOf(context))
                                    .round()
                                    .clamp(400, 1600),
                            placeholder: (_, __) => Container(
                              color: Colors.grey.shade200,
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: Colors.grey.shade300,
                              child: const Icon(Icons.home, size: 80),
                            ),
                          ),
                        )
                      : Container(
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.home, size: 80),
                        ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        priceLabel,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text('${listing.town}, ${listing.country}'),
                      Text(listing.fullAddress),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          Chip(label: Text(listing.purposeLabel)),
                          Chip(label: Text('${listing.bedrooms} bedrooms')),
                          Chip(label: Text(listing.propertyTypeLabel)),
                          if (!listing.isAvailable)
                            Chip(
                              label: Text(
                                listing.isForRent ? 'Currently rented' : 'Sold',
                              ),
                              backgroundColor: const Color(0xFFFFCDD2),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      PropertyContactRow(
                        phone: listing.contactPhone,
                        listingTitle: listing.title,
                        town: listing.town,
                      ),
                      const SizedBox(height: 16),
                      if (listing.hasPanorama) ...[
                        PanoramaViewerWidget(imageUrl: listing.panoramaUrl),
                        const SizedBox(height: 16),
                      ],
                      Row(
                        children: [
                          Text('AI Summary',
                              style: Theme.of(context).textTheme.titleMedium),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _loadingSummary
                                ? null
                                : () => _loadSummary(listing),
                            icon: const Icon(Icons.auto_awesome, size: 18),
                            label: const Text('Generate'),
                          ),
                        ],
                      ),
                      if (_loadingSummary)
                        const LinearProgressIndicator()
                      else if (_aiSummary != null)
                        Text(_aiSummary!)
                      else
                        const Text(
                          'Tap Generate for a Gemini-powered marketing summary.',
                        ),
                      const SizedBox(height: 16),
                      Text('Description',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(listing.description),
                      const SizedBox(height: 16),
                      if (listing.amenities.isNotEmpty) ...[
                        Text('Amenities',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: listing.amenities
                              .map((a) => Chip(label: Text(a)))
                              .toList(),
                        ),
                        const SizedBox(height: 16),
                      ],
                      _ReviewsSection(listingId: listing.id),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () =>
                          launchPhoneCall(context, listing.contactPhone),
                      icon: const Icon(Icons.phone),
                      label: const Text('Call'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => launchWhatsApp(
                        context,
                        listing.contactPhone,
                        listingTitle: listing.title,
                        town: listing.town,
                      ),
                      icon: const WhatsAppIcon(size: 20),
                      label: const Text('WhatsApp'),
                      style: FilledButton.styleFrom(
                        foregroundColor: WhatsAppIcon.brandDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'Inquire',
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => InquirySheet(listing: listing),
                    ),
                    icon: const Icon(Icons.mail_outline),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'In-app chat',
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => ChatSheet(listing: listing),
                    ),
                    icon: const Icon(Icons.forum_outlined),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReviewsSection extends ConsumerWidget {
  const _ReviewsSection({required this.listingId});

  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder(
      future: ref.read(listingRepositoryProvider).getReviews(listingId),
      builder: (context, snap) {
        final reviews = snap.data ?? [];
        if (reviews.isEmpty) return const SizedBox();
        final avg = reviews.map((r) => r.rating).reduce((a, b) => a + b) /
            reviews.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reviews (${avg.toStringAsFixed(1)} ★)',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...reviews.map(
              (r) => ListTile(
                leading: CircleAvatar(child: Text('${r.rating}')),
                title: Text(r.tenantName),
                subtitle: Text(r.feedback),
              ),
            ),
          ],
        );
      },
    );
  }
}
