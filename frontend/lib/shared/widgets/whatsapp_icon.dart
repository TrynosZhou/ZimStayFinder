import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Standard WhatsApp brand mark (Font Awesome).
class WhatsAppIcon extends StatelessWidget {
  const WhatsAppIcon({
    super.key,
    this.size = 22,
    this.color = brandGreen,
  });

  final double size;
  final Color color;

  static const Color brandGreen = Color(0xFF25D366);
  static const Color brandDark = Color(0xFF128C7E);

  @override
  Widget build(BuildContext context) {
    return FaIcon(
      FontAwesomeIcons.whatsapp,
      size: size,
      color: color,
    );
  }
}
