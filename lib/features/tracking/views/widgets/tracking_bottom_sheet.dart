import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/api_client.dart';

class TrackingBottomSheet extends StatefulWidget {
  final bool isTrackingDonor;
  final String? donorName;
  final String? donorId;
  final String? hospitalName;
  final String? hospitalUserId;
  final bool isDonor;
  final String status;
  final bool myPositionActive;
  final VoidCallback onMarkArrived;

  const TrackingBottomSheet({
    super.key,
    required this.isTrackingDonor,
    this.donorName,
    this.donorId,
    this.hospitalName,
    this.hospitalUserId,
    required this.isDonor,
    required this.status,
    required this.myPositionActive,
    required this.onMarkArrived,
  });

  @override
  State<TrackingBottomSheet> createState() => _TrackingBottomSheetState();
}

class _TrackingBottomSheetState extends State<TrackingBottomSheet> {
  // Send message — donor messages hospital, hospital messages donor
  Future<void> _sendMessage() async {
    final isDonorSending = widget.isDonor;

    // Who receives the message
    final receiverId = isDonorSending ? widget.hospitalUserId : widget.donorId;

    final receiverName = isDonorSending
        ? (widget.hospitalName ?? 'Hospital')
        : (widget.donorName ?? 'Donor');

    final msgTitle = isDonorSending
        ? 'Message from Donor'
        : 'Message from Hospital';

    final hintText = isDonorSending
        ? 'e.g. I am on my way, arriving in 10 minutes...'
        : 'e.g. We are ready for you, please hurry...';

    if (receiverId == null) return;

    final controller = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Message to $receiverName',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: GoogleFonts.inter(
              color: AppColors.inkTertiary,
              fontSize: 13,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(color: AppColors.inkSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );

    if (sent == true && controller.text.trim().isNotEmpty) {
      try {
        await http.post(
          Uri.parse('$kBaseUrl/notifications/send'),
          headers: apiHeaders,
          body: jsonEncode({
            'receiver_id': receiverId,
            'notif_type': 'SYSTEM_ALERT',
            'title': msgTitle,
            'message': controller.text.trim(),
          }),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Message sent to $receiverName!',
                style: GoogleFonts.inter(),
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      } catch (_) {}
    }
  }

  // Mark arrived with time confirmation
  Future<void> _markArrived() async {
    final now = TimeOfDay.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Confirm Arrival',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    color: AppColors.success,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    timeStr,
                    style: GoogleFonts.inter(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${widget.donorName ?? 'Donor'} has arrived at $timeStr',
              style: GoogleFonts.inter(
                color: AppColors.inkSecondary,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(color: AppColors.inkSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      widget.onMarkArrived();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Arrival confirmed at $timeStr',
              style: GoogleFonts.inter(),
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primarySoft,
                    child: Text(
                      widget.isTrackingDonor
                          ? (widget.donorName
                                    ?.split(' ')
                                    .map((w) => w[0])
                                    .join() ??
                                'D')
                          : (AuthState.name.isNotEmpty
                                ? AuthState.name
                                      .split(' ')
                                      .map((w) => w[0])
                                      .join()
                                : '?'),
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isTrackingDonor
                          ? (widget.donorName ?? 'Donor')
                          : AuthState.name,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.water_drop_rounded,
                          size: 12,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          widget.isTrackingDonor
                              ? 'Donor'
                              : '${AuthState.user?['blood_type'] ?? '?'}${AuthState.user?['rh_factor'] ?? ''} • Donor',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              TrackingStatusBadge(status: widget.status),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 16),

          Row(
            children: [
              TrackingInfoCard(
                icon: Icons.location_on_outlined,
                label: 'GPS',
                value: widget.myPositionActive ? 'Active' : 'Off',
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              TrackingInfoCard(
                icon: Icons.gps_fixed_outlined,
                label: 'Tracking',
                value: widget.isTrackingDonor ? 'Donor' : 'Self',
                color: AppColors.success,
              ),
              const SizedBox(width: 12),
              TrackingInfoCard(
                icon: Icons.update_rounded,
                label: 'Updates',
                value: widget.isDonor ? 'Live' : '5s',
                color: AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              // Message button (replaces Call)
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.message_outlined, size: 16),
                  label: const Text('Message'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _sendMessage,
                ),
              ),
              const SizedBox(width: 12),
              // Mark Arrived with time confirmation
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: Text(
                    widget.status == 'Arrived' ? 'Arrived ✓' : 'Mark Arrived',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.status == 'Arrived'
                        ? AppColors.success.withValues(alpha: 0.7)
                        : AppColors.success,
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: widget.status == 'Arrived' ? null : _markArrived,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TrackingStatusBadge extends StatelessWidget {
  final String status;
  const TrackingStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final isEnRoute = status == 'En Route';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: (isEnRoute ? AppColors.warning : AppColors.success).withValues(
          alpha: 0.1,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isEnRoute ? AppColors.warning : AppColors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isEnRoute ? AppColors.warning : AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}

class TrackingInfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const TrackingInfoCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
