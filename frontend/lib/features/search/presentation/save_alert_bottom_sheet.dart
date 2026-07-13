import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:zimstay_finder/domain/models/saved_filter_model.dart';
import 'package:zimstay_finder/domain/models/search_filter.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';

class SaveAlertBottomSheet extends ConsumerStatefulWidget {
  const SaveAlertBottomSheet({super.key, required this.filter});

  final SearchFilter filter;

  @override
  ConsumerState<SaveAlertBottomSheet> createState() =>
      _SaveAlertBottomSheetState();
}

class _SaveAlertBottomSheetState extends ConsumerState<SaveAlertBottomSheet> {
  final _nameController = TextEditingController();
  bool _pushEnabled = true;
  bool _emailEnabled = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Save search alert', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Alert name'),
          ),
          SwitchListTile(
            title: const Text('Push notifications'),
            value: _pushEnabled,
            onChanged: (v) => setState(() => _pushEnabled = v),
          ),
          SwitchListTile(
            title: const Text('Email notifications'),
            value: _emailEnabled,
            onChanged: (v) => setState(() => _emailEnabled = v),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              final user = ref.read(authStateProvider).valueOrNull;
              if (user == null) return;
              final name = _nameController.text.trim();
              if (name.isEmpty) return;
              await ref.read(listingRepositoryProvider).saveFilter(
                    SavedFilterModel(
                      id: const Uuid().v4(),
                      tenantId: user.id,
                      name: name,
                      country: widget.filter.country,
                      town: widget.filter.town,
                      maxPrice: widget.filter.maxPrice,
                      pushNotificationsEnabled: _pushEnabled,
                      emailNotificationsEnabled: _emailEnabled,
                    ),
                  );
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Search alert saved')),
                );
              }
            },
            child: const Text('Save alert'),
          ),
        ],
      ),
    );
  }
}
