import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:zimstay_finder/core/config/env_config.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/features/maps/presentation/schematic_map_view.dart';

class ListingsMapView extends StatefulWidget {
  const ListingsMapView({
    super.key,
    required this.listings,
    required this.onMarkerTap,
    this.internationalView = false,
  });

  final List<ListingModel> listings;
  final void Function(ListingModel) onMarkerTap;
  final bool internationalView;

  @override
  State<ListingsMapView> createState() => _ListingsMapViewState();
}

class _ListingsMapViewState extends State<ListingsMapView> {
  GoogleMapController? _controller;

  @override
  Widget build(BuildContext context) {
    if (!EnvConfig.hasMapsKey) {
      return SchematicMapView(
        listings: widget.listings,
        onMarkerTap: widget.onMarkerTap,
        internationalView: widget.internationalView,
      );
    }

    final initialPosition = widget.internationalView
        ? const LatLng(20, 0)
        : const LatLng(
            AppConstants.zimbabweCenterLat,
            AppConstants.zimbabweCenterLng,
          );

    final markers = widget.listings.map((l) {
      return Marker(
        markerId: MarkerId(l.id),
        position: LatLng(l.latitude, l.longitude),
        infoWindow: InfoWindow(
          title: '${l.purposeLabel}: ${l.title}',
          snippet: l.isForRent
              ? '\$${l.price.toStringAsFixed(0)}/mo · ${l.contactPhone}'
              : '\$${l.price.toStringAsFixed(0)} sale · ${l.contactPhone}',
          onTap: () => widget.onMarkerTap(l),
        ),
        onTap: () => widget.onMarkerTap(l),
      );
    }).toSet();

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: initialPosition,
        zoom: widget.internationalView ? 2 : AppConstants.defaultZoom,
      ),
      markers: markers,
      onMapCreated: (c) => _controller = c,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: true,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
