import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Renders a listing photo so images of any aspect ratio / resolution stay
/// clearly visible. Uses a fixed aspect frame with cover-fit and downsamples
/// for the device pixel ratio to keep large phone photos sharp and fast.
class PropertyPhoto extends StatelessWidget {
  const PropertyPhoto({
    super.key,
    required this.url,
    this.aspectRatio = 16 / 10,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String url;
  final double aspectRatio;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final cacheWidth = (screenWidth * dpr).round().clamp(400, 1600);

    Widget image = CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      filterQuality: FilterQuality.medium,
      memCacheWidth: cacheWidth,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (_, __) => Container(
        color: Colors.grey.shade200,
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      errorWidget: (_, __, ___) => Container(
        color: Colors.grey.shade300,
        child: Icon(Icons.home, size: 48, color: Colors.grey.shade600),
      ),
    );

    if (borderRadius != null) {
      image = ClipRRect(borderRadius: borderRadius!, child: image);
    }

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ColoredBox(
        color: Colors.grey.shade200,
        child: image,
      ),
    );
  }
}
