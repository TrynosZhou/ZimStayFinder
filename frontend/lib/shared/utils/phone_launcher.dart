import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> launchPhoneCall(BuildContext context, String phone) async {
  final trimmed = phone.trim();
  if (trimmed.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No contact number available')),
    );
    return;
  }

  final uri = Uri.parse('tel:$trimmed');
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
    return;
  }

  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not dial $trimmed')),
    );
  }
}

/// Digits-only international number for wa.me (e.g. +263 77… → 26377…).
String whatsAppDigits(String phone) {
  var digits = phone.replaceAll(RegExp(r'[^\d]'), '');
  // Local Zimbabwe mobiles often stored as 07… — normalize to 263…
  if (digits.startsWith('0') && digits.length >= 9) {
    digits = '263${digits.substring(1)}';
  }
  return digits;
}

/// Opens WhatsApp chat. Prefills [customMessage], or a listing enquiry when
/// [listingTitle] / [town] are set.
Future<void> launchWhatsApp(
  BuildContext context,
  String phone, {
  String? listingTitle,
  String? town,
  String? customMessage,
}) async {
  final digits = whatsAppDigits(phone);
  if (digits.isEmpty || digits.length < 8) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No WhatsApp number available')),
      );
    }
    return;
  }

  final String text;
  if (customMessage != null && customMessage.trim().isNotEmpty) {
    text = customMessage.trim();
  } else {
    final buffer = StringBuffer(
      "Hi, I'm interested in your property listing on ZimStay Finder",
    );
    if (listingTitle != null && listingTitle.trim().isNotEmpty) {
      buffer.write(': "${listingTitle.trim()}"');
    }
    if (town != null && town.trim().isNotEmpty) {
      buffer.write(' in ${town.trim()}');
    }
    buffer.write('. Is it still available?');
    text = buffer.toString();
  }

  final uri = Uri.https('wa.me', '/$digits', {'text': text});

  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open WhatsApp')),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open WhatsApp. Is it installed?'),
        ),
      );
    }
  }
}
