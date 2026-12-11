import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocationPickerResult {
  const LocationPickerResult({required this.location, required this.address});

  final LatLng location;
  final String address;
}

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, required this.initialLocation});

  final LatLng initialLocation;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  late LatLng cameraTarget = widget.initialLocation;
  bool confirming = false;

  Future<void> _confirmLocation() async {
    setState(() => confirming = true);
    final latitude = cameraTarget.latitude;
    final longitude = cameraTarget.longitude;
    var address = 'Koordinat: ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

    try {
      final placemarks = await Geocoding(locale: const Locale('id', 'ID'))
          .placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final parts = [
          place.name,
          place.street,
          place.subLocality,
          place.locality,
          place.subAdministrativeArea,
          place.administrativeArea,
          place.postalCode,
        ]
            .whereType<String>()
            .map((part) => part.trim())
            .where((part) => part.isNotEmpty)
            .toSet()
            .toList();
        if (parts.isNotEmpty) address = parts.join(', ');
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Alamat tidak ditemukan; kolom diisi koordinat. ($error)'),
        ),
      );
    }

    if (!mounted) return;
    Navigator.of(context).pop(
      LocationPickerResult(
        location: cameraTarget,
        address: address,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Pilih Lokasi')),
        body: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: widget.initialLocation,
                zoom: 16,
              ),
              onCameraMove: (position) => cameraTarget = position.target,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
              mapToolbarEnabled: false,
            ),
            const SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Text(
                        'Geser peta sampai pin berada di lokasi yang tepat',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const IgnorePointer(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 42),
                  child: Icon(
                    Icons.location_pin,
                    color: Color(0xFF007975),
                    size: 52,
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: confirming ? null : _confirmLocation,
                      icon: confirming
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check),
                      label: Text(confirming ? 'Mencari alamat...' : 'Gunakan lokasi ini'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
