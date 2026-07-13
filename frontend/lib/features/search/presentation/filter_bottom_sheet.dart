import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/domain/models/search_filter.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';

class FilterBottomSheet extends ConsumerStatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  ConsumerState<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  late String _town;
  late String _country;
  double? _minPrice;
  double? _maxPrice;
  PropertyType? _propertyType;
  int? _bedrooms;
  final _selectedAmenities = <String>{};
  late bool _availableOnly;
  ListingPurpose? _listingPurpose;

  @override
  void initState() {
    super.initState();
    final f = ref.read(searchFilterProvider);
    _town = f.town;
    _country = f.country;
    _minPrice = f.minPrice;
    _maxPrice = f.maxPrice;
    _propertyType = f.propertyType;
    _bedrooms = f.bedrooms;
    _selectedAmenities.addAll(f.amenities);
    _availableOnly = f.availableOnly;
    _listingPurpose = f.listingPurpose;
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (_, controller) => Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          controller: controller,
          children: [
            Text('Filters', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _town,
              decoration: const InputDecoration(labelText: 'Town'),
              items: AppConstants.zimbabweTowns
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _town = v ?? 'All'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _country,
              decoration: const InputDecoration(labelText: 'Country'),
              items: AppConstants.internationalCountries
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _country = v ?? 'Zimbabwe'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ListingPurpose?>(
              value: _listingPurpose,
              decoration: const InputDecoration(labelText: 'Listing type'),
              items: const [
                DropdownMenuItem(value: null, child: Text('All')),
                DropdownMenuItem(
                  value: ListingPurpose.rent,
                  child: Text('To Let'),
                ),
                DropdownMenuItem(
                  value: ListingPurpose.sale,
                  child: Text('For Sale'),
                ),
              ],
              onChanged: (v) => setState(() => _listingPurpose = v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    decoration: const InputDecoration(labelText: 'Min price (USD)'),
                    keyboardType: TextInputType.number,
                    initialValue: _minPrice?.toString() ?? '',
                    onChanged: (v) => _minPrice = double.tryParse(v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    decoration: const InputDecoration(labelText: 'Max price (USD)'),
                    keyboardType: TextInputType.number,
                    initialValue: _maxPrice?.toString() ?? '',
                    onChanged: (v) => _maxPrice = double.tryParse(v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PropertyType?>(
              value: _propertyType,
              decoration: const InputDecoration(labelText: 'Property type'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Any')),
                ...PropertyType.values.map(
                  (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                ),
              ],
              onChanged: (v) => setState(() => _propertyType = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              value: _bedrooms,
              decoration: const InputDecoration(labelText: 'Bedrooms'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Any')),
                ...List.generate(
                  6,
                  (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}')),
                ),
              ],
              onChanged: (v) => setState(() => _bedrooms = v),
            ),
            const SizedBox(height: 12),
            Text('Amenities', style: Theme.of(context).textTheme.titleSmall),
            Wrap(
              spacing: 8,
              children: AppConstants.amenities.map((a) {
                final selected = _selectedAmenities.contains(a);
                return FilterChip(
                  label: Text(a),
                  selected: selected,
                  onSelected: (s) => setState(() {
                    if (s) {
                      _selectedAmenities.add(a);
                    } else {
                      _selectedAmenities.remove(a);
                    }
                  }),
                );
              }).toList(),
            ),
            SwitchListTile(
              title: const Text('Available only'),
              value: _availableOnly,
              onChanged: (v) => setState(() => _availableOnly = v),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    ref.read(searchFilterProvider.notifier).state =
                        const SearchFilter();
                    context.pop();
                  },
                  child: const Text('Reset'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    ref.read(searchFilterProvider.notifier).state = SearchFilter(
                      town: _town,
                      country: _country,
                      minPrice: _minPrice,
                      maxPrice: _maxPrice,
                      propertyType: _propertyType,
                      bedrooms: _bedrooms,
                      amenities: _selectedAmenities.toList(),
                      availableOnly: _availableOnly,
                      listingPurpose: _listingPurpose,
                    );
                    context.pop();
                  },
                  child: const Text('Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
