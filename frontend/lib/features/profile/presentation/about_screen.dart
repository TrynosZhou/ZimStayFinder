import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/shared/utils/phone_launcher.dart';
import 'package:zimstay_finder/shared/widgets/home_icon_button.dart';
import 'package:zimstay_finder/shared/widgets/whatsapp_icon.dart';

/// Describes the purpose of ZimStay Finder for owners and tenants.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _openDeveloperLink(BuildContext context) async {
    final raw = AppConstants.developerLinkUrl.trim();
    if (raw.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${AppConstants.developerName} — ${AppConstants.developerTitle}',
          ),
        ),
      );
      return;
    }
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open developer link')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
        actions: const [HomeIconButton()],
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(20, 16, 20, 32 + bottomInset),
        children: [
          Center(
            child: Icon(Icons.home_work, size: 64, color: primary),
          ),
          const SizedBox(height: 12),
          Text(
            AppConstants.appName,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppConstants.appTagline,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Version ${AppConstants.appVersion}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          Text('Developer', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Material(
            color: primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _openDeveloperLink(context),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: primary.withValues(alpha: 0.2),
                            backgroundImage: const AssetImage(
                              AppConstants.developerPhotoAsset,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Developed by',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  AppConstants.developerName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: primary,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                    decorationColor: primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  AppConstants.developerQualification,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  AppConstants.developerTitle,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 20),
                  _DeveloperContactTile(
                    icon: Icon(Icons.phone, size: 20, color: primary),
                    label: 'Phone',
                    value: AppConstants.developerPhone,
                    onTap: () => launchPhoneCall(
                      context,
                      AppConstants.developerPhone,
                    ),
                  ),
                  _DeveloperContactTile(
                    icon: const WhatsAppIcon(size: 20),
                    label: 'WhatsApp',
                    value: AppConstants.developerWhatsApp,
                    onTap: () => launchWhatsApp(
                      context,
                      AppConstants.developerWhatsApp,
                      customMessage:
                          'Hi ${AppConstants.developerName}, I contacted you '
                          'from the ZimStay Finder About page.',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text('Our purpose', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            AppConstants.appPurpose,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 28),
          Text('Who it is for', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          const _AudienceCard(
            icon: Icons.search,
            title: 'Tenants & buyers',
            body:
                'Search homes to let or for sale by town, view photos and '
                'details, call or WhatsApp the owner, send inquiries, and '
                'save favourites.',
          ),
          const SizedBox(height: 10),
          const _AudienceCard(
            icon: Icons.home_work_outlined,
            title: 'Property owners',
            body:
                'Publish listings with photos, set rent or sale price, manage '
                'availability, and receive calls, WhatsApp messages, and '
                'inquiries from interested customers.',
          ),
          const SizedBox(height: 28),
          Text('What you can do', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const _FeatureLine(
            icon: Icons.photo_library_outlined,
            text: 'Browse property photos and full listing details',
          ),
          const _FeatureLine(
            icon: Icons.location_city_outlined,
            text:
                'Filter by Zimbabwe towns and listing type (to let / for sale)',
          ),
          const _FeatureLine(
            icon: Icons.phone_outlined,
            text: 'Call owners using the number on each listing',
          ),
          const _FeatureLine(
            icon: Icons.chat,
            text: 'Message owners directly on WhatsApp',
          ),
          const _FeatureLine(
            icon: Icons.cloud_sync_outlined,
            text: 'Sync listings with the cloud and browse offline',
          ),
          const SizedBox(height: 28),
          Text(
            'Built for Zimbabwe — helping people find a place to stay, '
            'and helping owners reach the right tenants and buyers.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeveloperContactTile extends StatelessWidget {
  const _DeveloperContactTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          children: [
            SizedBox(width: 28, child: Center(child: icon)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _AudienceCard extends StatelessWidget {
  const _AudienceCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(body, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
