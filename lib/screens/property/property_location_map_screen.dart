import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class PropertyLocationMapScreen extends StatefulWidget {
  final double latitude;
  final double longitude;
  final String address;

  const PropertyLocationMapScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.address,
  });

  @override
  State<PropertyLocationMapScreen> createState() =>
      _PropertyLocationMapScreenState();
}

class _PropertyLocationMapScreenState
    extends State<PropertyLocationMapScreen> {
  GoogleMapController? mapController;

  late LatLng propertyLocation;

  @override
  void initState() {
    super.initState();

    propertyLocation = LatLng(
      widget.latitude,
      widget.longitude,
    );
  }

  void confirmLocation() {
    Navigator.pop(
      context,
      {
        'latitude': widget.latitude,
        'longitude': widget.longitude,
        'address': widget.address,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm Property Location'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: propertyLocation,
              zoom: 17,
            ),
            markers: {
              Marker(
                markerId: const MarkerId('property_location'),
                position: propertyLocation,
                infoWindow: InfoWindow(
                  title: 'Property Location',
                  snippet: widget.address,
                ),
              ),
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            zoomControlsEnabled: true,
            mapToolbarEnabled: true,
            onMapCreated: (controller) {
              mapController = controller;
            },
          ),

          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: Card(
              elevation: 5,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Property Location',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      widget.address,
                      style: const TextStyle(
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: confirmLocation,
                        icon: const Icon(Icons.check),
                        label: const Text('Confirm Location'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}