import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:zimstay_finder/core/config/providers.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/utils/listing_parser.dart';
import 'package:zimstay_finder/data/remote/places_service.dart';
import 'package:zimstay_finder/data/remote/upload_service.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/features/owner/presentation/subscription_plans_screen.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';
import 'package:zimstay_finder/data/remote/subscriptions_api_service.dart';

/// Add/Edit listing form. Pass [existingListing] to edit a previously
/// published property (including replacing/adding its photos) instead of
/// creating a brand new one.
class AddListingScreen extends ConsumerStatefulWidget {
  const AddListingScreen({super.key, this.existingListing});

  final ListingModel? existingListing;

  bool get isEditing => existingListing != null;

  @override
  ConsumerState<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends ConsumerState<AddListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController(text: '+26377');
  final _panoramaController = TextEditingController();
  String _town = AppConstants.defaultTown;
  String _country = AppConstants.defaultCountry;
  PropertyType _propertyType = PropertyType.house;
  ListingPurpose _listingPurpose = ListingPurpose.rent;
  final _amenities = <String>{};
  final _imagePaths = <String>[];
  double _lat = AppConstants.harareLat;
  double _lng = AppConstants.harareLng;
  List<PlaceSuggestion> _suggestions = [];
  bool _aiLoading = false;
  bool _submitting = false;
  bool _uploadingPhotos = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingListing;
    if (existing != null) {
      _titleController.text = existing.title;
      _descriptionController.text = existing.description;
      _priceController.text = existing.price.toStringAsFixed(
        existing.price.truncateToDouble() == existing.price ? 0 : 2,
      );
      _addressController.text = existing.streetAddress;
      _phoneController.text = existing.contactPhone;
      _panoramaController.text = existing.panoramaUrl;
      _town = existing.town;
      _country = existing.country;
      _propertyType = existing.propertyType;
      _listingPurpose = existing.listingPurpose;
      _amenities.addAll(existing.amenities);
      // Drop stale local-device paths left by older publishes so the edit
      // form never tries to preview unusable files.
      _imagePaths.addAll(
        existing.imageUrls.where(
          (u) => u.startsWith('http://') || u.startsWith('https://'),
        ),
      );
      _lat = existing.latitude;
      _lng = existing.longitude;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _panoramaController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final remaining =
        AppConstants.maxListingPhotos - _imagePaths.length;
    if (remaining <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Free listings allow up to ${AppConstants.maxListingPhotos} photos',
            ),
          ),
        );
      }
      return;
    }
    final images = await picker.pickMultiImage(
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );
    setState(() {
      _imagePaths.addAll(images.map((i) => i.path).take(remaining));
    });
    if (images.length > remaining && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Only ${AppConstants.maxListingPhotos} photos allowed on free listings',
          ),
        ),
      );
    }
  }

  void _removeImage(int index) {
    setState(() => _imagePaths.removeAt(index));
  }

  Future<void> _generateDescription() async {
    setState(() => _aiLoading = true);
    final gemini = ref.read(geminiServiceProvider);
    final price = double.tryParse(_priceController.text) ?? 0;
    final text = await gemini.generateDescription(
      title: _titleController.text,
      propertyType: _propertyType.label,
      town: _town,
      price: price,
      amenities: _amenities.toList(),
    );
    if (mounted) {
      setState(() {
        _descriptionController.text = text;
        _aiLoading = false;
      });
    }
  }

  Future<void> _onAddressChanged(String value) async {
    final places = ref.read(placesServiceProvider);
    final results = await places.autocomplete(value);
    setState(() => _suggestions = results);
  }

  Future<void> _selectPlace(PlaceSuggestion suggestion) async {
    final places = ref.read(placesServiceProvider);
    final details = await places.getPlaceDetails(suggestion.placeId);
    if (details != null) {
      setState(() {
        _addressController.text = details.formattedAddress;
        _lat = details.latitude;
        _lng = details.longitude;
        if (details.town.isNotEmpty) _town = details.town;
        _suggestions = [];
      });
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all required fields marked with *'),
        ),
      );
      return;
    }
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null || !user.isOwner) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Owner account required')),
      );
      return;
    }

    setState(() => _submitting = true);

    List<String> imageUrls = _imagePaths;
    if (_imagePaths.isNotEmpty) {
      setState(() => _uploadingPhotos = true);
      imageUrls = await ref.read(uploadServiceProvider).uploadImages(_imagePaths);
      if (mounted) setState(() => _uploadingPhotos = false);
    }
    // Never persist local device paths — they only work on one phone.
    imageUrls = imageUrls
        .where((u) => u.startsWith('http://') || u.startsWith('https://'))
        .toList();

    final existing = widget.existingListing;
    final listing = ListingModel(
      id: existing?.id ?? const Uuid().v4(),
      ownerId: existing?.ownerId ?? user.id,
      ownerName: existing?.ownerName ?? user.name,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      price: double.parse(_priceController.text),
      country: _country,
      town: _town,
      streetAddress: _addressController.text.trim(),
      amenities: _amenities.toList(),
      imageUrls: imageUrls,
      panoramaUrl: _panoramaController.text.trim(),
      listingPurpose: _listingPurpose,
      isAvailable: existing?.isAvailable ?? true,
      contactPhone: _phoneController.text.trim(),
      latitude: _lat,
      longitude: _lng,
      timestamp: existing?.timestamp ?? DateTime.now(),
    );

    final photosDropped = _imagePaths.isNotEmpty && imageUrls.isEmpty;

    try {
      if (widget.isEditing) {
        await ref.read(listingRepositoryProvider).updateListing(listing);
      } else {
        await ref.read(listingRepositoryProvider).addListing(listing);
      }
      if (mounted) {
        ref.invalidate(listingsProvider);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              photosDropped
                  ? '${widget.isEditing ? "Listing updated" : "Property published"}, but photos failed to upload — check your connection and try again.'
                  : (widget.isEditing
                      ? 'Listing updated'
                      : (_listingPurpose == ListingPurpose.rent
                          ? 'Property published — now listed to let'
                          : 'Property published — now listed for sale')),
            ),
          ),
        );
      }
    } on PlanLimitException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const SubscriptionPlansScreen(highlightLimit: true),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit listing' : 'Add listing'),
        actions: const [HomeIconButton()],
      ),
      // Publish button lives outside the scrollable form and stays pinned
      // to the bottom of the screen, so owners can always see and tap it
      // without hunting for it at the end of a long form.
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(widget.isEditing ? Icons.save : Icons.publish),
            label: Text(
              _submitting
                  ? (_uploadingPhotos
                      ? 'Uploading photos…'
                      : (widget.isEditing ? 'Saving…' : 'Publishing…'))
                  : (widget.isEditing
                      ? 'Save changes'
                      : (_listingPurpose == ListingPurpose.rent
                          ? 'Publish — List to Let'
                          : 'Publish — List for Sale')),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: FilledButton.styleFrom(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title *'),
              validator: ListingValidator.title,
            ),
            const SizedBox(height: 12),
            SegmentedButton<ListingPurpose>(
              segments: const [
                ButtonSegment(
                  value: ListingPurpose.rent,
                  label: Text('To Let'),
                  icon: Icon(Icons.key),
                ),
                ButtonSegment(
                  value: ListingPurpose.sale,
                  label: Text('For Sale'),
                  icon: Icon(Icons.sell),
                ),
              ],
              selected: {_listingPurpose},
              onSelectionChanged: (s) =>
                  setState(() => _listingPurpose = s.first),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PropertyType>(
              value: _propertyType,
              decoration: const InputDecoration(labelText: 'Property type'),
              items: PropertyType.values
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                  .toList(),
              onChanged: (v) => setState(() => _propertyType = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              decoration: InputDecoration(
                labelText: '${_listingPurpose.priceLabel} *',
              ),
              keyboardType: TextInputType.number,
              validator: ListingValidator.price,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _town,
              decoration: const InputDecoration(labelText: 'Town'),
              items: AppConstants.zimbabweTowns
                  .where((t) => t != 'All')
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _town = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(labelText: 'Street address *'),
              validator: (v) => ListingValidator.requiredField(v, 'Address'),
              onChanged: _onAddressChanged,
            ),
            ..._suggestions.map(
              (s) => ListTile(
                title: Text(s.description),
                onTap: () => _selectPlace(s),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Contact phone (tenants will call this) *',
                hintText: '+26377...',
              ),
              validator: ListingValidator.phone,
            ),
            const SizedBox(height: 12),
            Text('Amenities', style: Theme.of(context).textTheme.titleSmall),
            Wrap(
              spacing: 8,
              children: AppConstants.amenities.map((a) {
                return FilterChip(
                  label: Text(a),
                  selected: _amenities.contains(a),
                  onSelected: (s) => setState(() {
                    if (s) {
                      _amenities.add(a);
                    } else {
                      _amenities.remove(a);
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      alignLabelWithHint: true,
                    ),
                    maxLines: 5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _aiLoading ? null : _generateDescription,
              icon: _aiLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: const Text('AI description (Gemini)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _panoramaController,
              decoration: const InputDecoration(
                labelText: '360° panorama URL (optional)',
                hintText: 'Equirectangular image URL',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickImages,
              icon: const Icon(Icons.photo_library),
              label: Text(
                'Photos (${_imagePaths.length}/${AppConstants.maxListingPhotos})',
              ),
            ),
            if (_imagePaths.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _imagePaths.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final path = _imagePaths[index];
                    final isRemote =
                        path.startsWith('http://') || path.startsWith('https://');
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: isRemote
                              ? CachedNetworkImage(
                                  imageUrl: path,
                                  width: 90,
                                  height: 90,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => Container(
                                    width: 90,
                                    height: 90,
                                    color: Colors.grey.shade300,
                                    child: const Icon(Icons.broken_image),
                                  ),
                                )
                              : Image.file(
                                  File(path),
                                  width: 90,
                                  height: 90,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 90,
                                    height: 90,
                                    color: Colors.grey.shade300,
                                    child: const Icon(Icons.broken_image),
                                  ),
                                ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => _removeImage(index),
                            child: const CircleAvatar(
                              radius: 11,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.close, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
