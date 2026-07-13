import 'package:flutter/material.dart';
import 'package:panorama_viewer/panorama_viewer.dart';

/// Interactive 360° equirectangular panorama viewer.
class PanoramaViewerWidget extends StatelessWidget {
  const PanoramaViewerWidget({
    super.key,
    required this.imageUrl,
    this.height = 240,
  });

  final String imageUrl;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.threesixty, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              '360° Virtual Tour',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            Text(
              'Drag to look around',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: PanoramaViewer(
              key: ValueKey(imageUrl),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: Colors.grey.shade200,
                    child: const Center(child: CircularProgressIndicator()),
                  );
                },
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.grey.shade300,
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.broken_image, size: 48),
                        SizedBox(height: 8),
                        Text('Panorama unavailable'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
