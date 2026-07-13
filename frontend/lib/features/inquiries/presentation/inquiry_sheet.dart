import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:zimstay_finder/domain/models/inquiry_model.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/listings/data/listing_repository.dart';
import 'package:zimstay_finder/features/notifications/data/notification_service.dart';

class InquirySheet extends ConsumerStatefulWidget {
  const InquirySheet({super.key, required this.listing});

  final ListingModel listing;

  @override
  ConsumerState<InquirySheet> createState() => _InquirySheetState();
}

class _InquirySheetState extends ConsumerState<InquirySheet> {
  final _messageController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;

    setState(() => _sending = true);
    try {
      final inquiry = InquiryModel(
        id: const Uuid().v4(),
        tenantId: user.id,
        listingId: widget.listing.id,
        listingTitle: widget.listing.title,
        agentName: user.name,
        agentEmail: user.email,
        message: message,
        timestamp: DateTime.now(),
      );
      await ref.read(listingRepositoryProvider).submitInquiry(inquiry);
      refreshProfileInbox(ref);
      await NotificationService.instance.showPropertyAlert(
        title: 'Inquiry sent',
        body: 'Your message was sent to ${widget.listing.ownerName}',
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Inquiry saved — check Profile → Inquiries / Chats'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send inquiry: $e')),
        );
      }
    }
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
          Text('Send inquiry', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('To: ${widget.listing.ownerName}'),
          const SizedBox(height: 16),
          TextField(
            controller: _messageController,
            decoration: const InputDecoration(
              labelText: 'Your message',
              hintText: 'I am interested in viewing this property...',
            ),
            maxLines: 4,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _sending ? null : _submit,
            child: _sending
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Send inquiry'),
          ),
        ],
      ),
    );
  }
}
