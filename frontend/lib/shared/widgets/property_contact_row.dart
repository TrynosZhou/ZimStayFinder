import 'package:flutter/material.dart';
import 'package:zimstay_finder/shared/utils/phone_launcher.dart';
import 'package:zimstay_finder/shared/widgets/whatsapp_icon.dart';

/// Shows owner contact with Call + WhatsApp actions for tenants/customers.
class PropertyContactRow extends StatelessWidget {
  const PropertyContactRow({
    super.key,
    required this.phone,
    this.compact = false,
    this.listingTitle,
    this.town,
  });

  final String phone;
  final bool compact;
  final String? listingTitle;
  final String? town;

  @override
  Widget build(BuildContext context) {
    if (phone.trim().isEmpty) {
      return Text(
        'Contact number not provided',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
      );
    }

    if (compact) {
      final primary = Theme.of(context).colorScheme.primary;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            InkWell(
              onTap: () => launchPhoneCall(context, phone),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'call',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.phone, size: 16, color: primary),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: Text(
                        phone,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => launchWhatsApp(
                context,
                phone,
                listingTitle: listingTitle,
                town: town,
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: WhatsAppIcon.brandDark,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('whatsapp'),
                  SizedBox(width: 4),
                  WhatsAppIcon(size: 20),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                Icons.phone,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Contact owner'),
                  Text(
                    phone,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => launchPhoneCall(context, phone),
              icon: const Icon(Icons.call, size: 18),
              label: const Text('Call'),
            ),
            const SizedBox(width: 6),
            FilledButton.tonalIcon(
              onPressed: () => launchWhatsApp(
                context,
                phone,
                listingTitle: listingTitle,
                town: town,
              ),
              icon: const WhatsAppIcon(size: 18),
              label: const Text('WhatsApp'),
              style: FilledButton.styleFrom(
                foregroundColor: WhatsAppIcon.brandDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
