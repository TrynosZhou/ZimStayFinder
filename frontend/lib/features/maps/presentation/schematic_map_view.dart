import 'package:flutter/material.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/extensions/extensions.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';

/// Fallback map when Google Maps API key is missing.
class SchematicMapView extends StatelessWidget {
  const SchematicMapView({
    super.key,
    required this.listings,
    required this.onMarkerTap,
    this.internationalView = false,
  });

  final List<ListingModel> listings;
  final void Function(ListingModel) onMarkerTap;
  final bool internationalView;

  @override
  Widget build(BuildContext context) {
    final centerLat = internationalView ? 0.0 : AppConstants.zimbabweCenterLat;
    final centerLng = internationalView ? 20.0 : AppConstants.zimbabweCenterLng;

    return CustomPaint(
      painter: _SchematicPainter(
        listings: listings,
        centerLat: centerLat,
        centerLng: centerLng,
        color: Theme.of(context).colorScheme.primary,
      ),
      child: Stack(
        children: [
          Positioned(
            top: 12,
            left: 12,
            child: Chip(
              label: Text(
                internationalView ? 'International view' : 'Zimbabwe view',
              ),
            ),
          ),
          ...listings.map((listing) {
            final x = _lonToX(listing.longitude, centerLng);
            final y = _latToY(listing.latitude, centerLat);
            return Positioned(
              left: x.clamp(20.0, 300.0),
              top: y.clamp(60.0, 400.0),
              child: GestureDetector(
                onTap: () => onMarkerTap(listing),
                child: Tooltip(
                  message:
                      '${listing.purposeLabel}: ${listing.title}\n'
                      '${listing.isForRent ? '${listing.price.toCurrency('USD')}/mo' : listing.price.toCurrency('USD')}\n'
                      '${listing.contactPhone}',
                  child: const Icon(Icons.location_on, color: Colors.red, size: 32),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  double _lonToX(double lon, double center) => 160 + (lon - center) * 8;
  double _latToY(double lat, double center) => 200 - (lat - center) * 8;
}

class _SchematicPainter extends CustomPainter {
  _SchematicPainter({
    required this.listings,
    required this.centerLat,
    required this.centerLng,
    required this.color,
  });

  final List<ListingModel> listings;
  final double centerLat;
  final double centerLng;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFE8F5E9);
    canvas.drawRect(Offset.zero & size, bg);

    final grid = Paint()
      ..color = Colors.green.shade100
      ..strokeWidth = 1;
    for (var i = 0.0; i < size.width; i += 40) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), grid);
    }
    for (var i = 0.0; i < size.height; i += 40) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), grid);
    }

    final border = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(16, 48, size.width - 32, size.height - 64),
        const Radius.circular(12),
      ),
      border,
    );
  }

  @override
  bool shouldRepaint(covariant _SchematicPainter oldDelegate) =>
      oldDelegate.listings != listings;
}
