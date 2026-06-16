import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/api_client.dart';
import '../data/tracking_service.dart';
import 'widgets/tracking_bottom_sheet.dart';

class LiveTrackingScreen extends StatefulWidget {
  final String? donorId;
  final String? donorName;
  final String? hospitalName;
  final String? hospitalUserId;
  final double? hospitalLat;
  final double? hospitalLng;

  const LiveTrackingScreen({
    super.key,
    this.donorId,
    this.donorName,
    this.hospitalName,
    this.hospitalUserId,
    this.hospitalLat,
    this.hospitalLng,
  });

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  final MapController _mapController = MapController();

  LatLng? _myPosition;
  LatLng? _trackedPosition;
  bool _loading = true;
  String _status = 'En Route';

  StreamSubscription<Position>? _positionStream;
  Timer? _pollTimer;

  bool get _isDonor => AuthState.role == 'DONOR';
  bool get _isTrackingDonor => widget.donorId != null;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _initLocation();
  }

  Future<void> _initLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final pos = await Geolocator.getCurrentPosition();
    _myPosition = LatLng(pos.latitude, pos.longitude);
    if (mounted) setState(() => _loading = false);

    if (_isDonor) {
      // If hospital location known, fit both points on map
      if (widget.hospitalLat != null &&
          widget.hospitalLng != null &&
          _myPosition != null) {
        final hospitalPos = LatLng(widget.hospitalLat!, widget.hospitalLng!);
        final bounds = LatLngBounds.fromPoints([_myPosition!, hospitalPos]);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _mapController.fitCamera(
            CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(60)),
          );
        });
      }

      _positionStream =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 10,
            ),
          ).listen((p) {
            _myPosition = LatLng(p.latitude, p.longitude);
            if (mounted) setState(() {});
            TrackingService.updateDonorLocation(
              p.latitude,
              p.longitude,
            ).catchError((_) {});
          });
    } else if (_isTrackingDonor) {
      _pollDonorLocation();
      _pollTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _pollDonorLocation(),
      );
    }
  }

  Future<void> _pollDonorLocation() async {
    try {
      final data = await TrackingService.getDonorLocation(widget.donorId!);
      if (mounted) {
        final donor = (data['donor'] as Map<String, dynamic>?) ?? data;
        _trackedPosition = LatLng(
          (donor['gps_lat'] as num).toDouble(),
          (donor['gps_lng'] as num).toDouble(),
        );
        setState(() {});
        if (_trackedPosition != null)
          _mapController.move(_trackedPosition!, 15);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _positionStream?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  LatLng get _initialCamera =>
      _myPosition ?? _trackedPosition ?? const LatLng(33.8938, 35.5018);

  @override
  Widget build(BuildContext context) {
    // Hospital destination marker
    final hospitalPos = widget.hospitalLat != null && widget.hospitalLng != null
        ? LatLng(widget.hospitalLat!, widget.hospitalLng!)
        : null;

    final markers = <Marker>[
      if (_myPosition != null)
        Marker(
          point: _myPosition!,
          width: 56,
          height: 56,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      if (_trackedPosition != null)
        Marker(
          point: _trackedPosition!,
          width: 56,
          height: 56,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.danger.withValues(alpha: 0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      if (hospitalPos != null)
        Marker(
          point: hospitalPos,
          width: 60,
          height: 70,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.danger.withValues(alpha: 0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Text(
                  widget.hospitalName ?? 'Hospital',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.location_pin, color: AppColors.danger, size: 32),
            ],
          ),
        ),
    ];

    // Route line from donor to hospital
    final routePoints = <LatLng>[];
    if (_myPosition != null && hospitalPos != null) {
      routePoints.addAll([_myPosition!, hospitalPos]);
    } else if (_trackedPosition != null && hospitalPos != null) {
      routePoints.addAll([_trackedPosition!, hospitalPos]);
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_back_ios_new,
              size: 18,
              color: AppColors.ink,
            ),
          ),
        ),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Live Tracking',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          _loading
              ? Container(
                  color: const Color(0xFFE8EDF0),
                  child: const Center(child: CircularProgressIndicator()),
                )
              : FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _initialCamera,
                    initialZoom: 15,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName:
                          'com.blooddonation.blood_donation_app',
                    ),
                    if (routePoints.length >= 2)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: routePoints,
                            color: AppColors.primary,
                            strokeWidth: 4.0,
                            isDotted: false,
                          ),
                        ],
                      ),
                    MarkerLayer(markers: markers),
                  ],
                ),

          // Center button
          Positioned(
            top: 100,
            right: 16,
            child: GestureDetector(
              onTap: () {
                final target = _myPosition ?? _trackedPosition;
                if (target != null) _mapController.move(target, 15);
              },
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.my_location,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
            ),
          ),

          // Bottom sheet
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: TrackingBottomSheet(
              isTrackingDonor: _isTrackingDonor,
              donorName: widget.donorName,
              donorId: widget.donorId,
              hospitalName: widget.hospitalName,
              hospitalUserId: widget.hospitalUserId,
              isDonor: _isDonor,
              status: _status,
              myPositionActive: _myPosition != null,
              onMarkArrived: () => setState(() => _status = 'Arrived'),
            ),
          ),
        ],
      ),
    );
  }
}
