import 'package:flutter/material.dart';

class LiveNotificationBanner extends StatelessWidget {
  const LiveNotificationBanner({
    super.key,
    required this.title,
    required this.message,
    required this.visible,
    this.onDismiss,
  });

  final String title;
  final String message;
  final bool visible;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      duration: const Duration(milliseconds: 300),
      offset: visible ? Offset.zero : const Offset(0, -1),
      child: visible
          ? Material(
              elevation: 4,
              color: Theme.of(context).colorScheme.primaryContainer,
              child: SafeArea(
                bottom: false,
                child: ListTile(
                  leading: const Icon(Icons.notifications_active),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(message),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: onDismiss,
                    tooltip: 'Dismiss',
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
