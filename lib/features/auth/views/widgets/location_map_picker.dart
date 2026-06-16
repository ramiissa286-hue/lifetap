import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_theme.dart';

class LocationMapPicker extends StatelessWidget {
  final LatLng selectedLocation;
  final MapController mapController;
  final bool loadingGps;
  final ValueChanged<LatLng> onTap;
  final VoidCallback onDetectGps;

  const LocationMapPicker({
    super.key,
    required this.selectedLocation,
    required this.mapController,
    required this.loadingGps,
    required this.onTap,
    required this.onDetectGps,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 260,
            child: Stack(children: [
              FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter: selectedLocation,
                  initialZoom: 13.0,
                  onTap: (_, point) => onTap(point),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.lifetap.app',
                  ),
                  MarkerLayer(markers: [
                    Marker(
                      point: selectedLocation,
                      width: 48, height: 48,
                      child: const Icon(Icons.location_pin, color: AppColors.primary, size: 48),
                    ),
                  ]),
                ],
              ),
              Positioned(
                top: 12, right: 12,
                child: GestureDetector(
                  onTap: loadingGps ? null : onDetectGps,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8)],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      loadingGps
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.my_location, size: 14, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text('Use GPS', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.info_outline, size: 14, color: AppColors.inkTertiary),
          const SizedBox(width: 6),
          Expanded(child: Text(
            'Lat: ${selectedLocation.latitude.toStringAsFixed(4)}, Lng: ${selectedLocation.longitude.toStringAsFixed(4)}',
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkTertiary),
          )),
        ]),
      ],
    );
  }
}
