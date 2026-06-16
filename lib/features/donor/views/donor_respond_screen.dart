import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/api_client.dart';
import '../data/donor_service.dart';
import 'widgets/respond_location_sheet.dart';
import '../../tracking/views/live_tracking_screen.dart';

/// Shown when a donor taps a REQUEST_ALERT notification to accept or decline.
/// [matchId] is required to call PATCH /api/matches/:matchId/respond.
class DonorRespondScreen extends StatefulWidget {
  final String matchId;
  final String? hospitalName;
  final String? bloodType;
  final bool isEmergency;
  final String? submitterUserId;
  final double? hospitalLat;
  final double? hospitalLng;

  const DonorRespondScreen({
    super.key,
    required this.matchId,
    this.hospitalName,
    this.bloodType,
    this.isEmergency = false,
    this.submitterUserId,
    this.hospitalLat,
    this.hospitalLng,
  });

  @override
  State<DonorRespondScreen> createState() => _DonorRespondScreenState();
}

class _DonorRespondScreenState extends State<DonorRespondScreen> {
  bool _locationGranted = false;
  bool _submitting = false;

  Future<void> _sendMessage() async {
    if (widget.submitterUserId == null) return;
    final controller = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Message to ${widget.hospitalName ?? 'Hospital'}',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'e.g. I am on my way, will arrive in 10 minutes...',
            hintStyle: GoogleFonts.inter(color: AppColors.inkTertiary, fontSize: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppColors.inkSecondary)),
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
            'receiver_id': widget.submitterUserId,
            'notif_type': 'SYSTEM_ALERT',
            'title': 'New Message',
            'message': controller.text.trim(),
          }),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Message sent to ${widget.hospitalName ?? 'Hospital'}',
              style: GoogleFonts.inter()),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ));
        }
      } catch (_) {}
    }
  }

  Future<void> _phoneShareDialog() async {
    final phone = AuthState.user?['phone'] as String? ?? '';

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.emergency_rounded, color: AppColors.danger, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text('Emergency Request',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16))),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            'This is an emergency. Would you like to share your phone number with the hospital so they can contact you directly?',
            style: GoogleFonts.inter(color: AppColors.inkSecondary, fontSize: 14),
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                const Icon(Icons.phone_rounded, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(phone, style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700, color: AppColors.primary)),
              ]),
            ),
          ],
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'no'),
            child: Text("Don't Share", style: GoogleFonts.inter(color: AppColors.inkSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, 'yes'),
            child: Text('Share & Accept', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (result == null) return; // dismissed

    // Store phone sharing preference in match via backend
    if (result == 'yes' && phone.isNotEmpty) {
      try {
        await http.patch(
          Uri.parse('$kBaseUrl/matches/${widget.matchId}/share-phone'),
          headers: apiHeaders,
          body: jsonEncode({'share_phone': true}),
        );
      } catch (_) {}
    }

    // Now show location sheet
    setState(() => _locationGranted = false);
    _locationSheet();
  }

  Future<void> _respond(String status) async {
    // For emergency requests, ask donor to share phone before location
    if (status == 'ACCEPTED' && widget.isEmergency && !_locationGranted) {
      await _phoneShareDialog();
      return;
    }
    if (status == 'ACCEPTED' && !_locationGranted) {
      _locationSheet();
      return;
    }
    setState(() => _submitting = true);
    try {
      await DonorService.respondToMatch(widget.matchId, status);
      if (!mounted) return;

      if (status == 'ACCEPTED') {
        // Pop first with ACCEPTED so notification screen marks it read
        Navigator.pop(context, 'ACCEPTED');
        // Then navigate to live tracking
        await Future.delayed(const Duration(milliseconds: 100));
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => LiveTrackingScreen(
                donorName: AuthState.name,
                hospitalName: widget.hospitalName,
                hospitalUserId: widget.submitterUserId,
              ),
            ),
          );
        }
      } else {
        Navigator.pop(context, status);
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.message, style: GoogleFonts.inter()),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _locationSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RespondLocationSheet(
        onAllow: () {
          Navigator.pop(context);
          setState(() => _locationGranted = true);
          _respond('ACCEPTED');
        },
        onCancel: () async {
          // Donor skips location sharing but still accepts the match
          Navigator.pop(context);
          await Future.delayed(const Duration(milliseconds: 300));
          setState(() => _locationGranted = true);
          _respond('ACCEPTED');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEmergency = widget.isEmergency;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, size: 16), onPressed: () => Navigator.pop(context)),
        title: const Text('Donation Request'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Hospital card
          Container(
            decoration: BoxDecoration(
              color: isEmergency ? AppColors.danger : AppColors.dark,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(
                color: (isEmergency ? AppColors.danger : AppColors.dark).withOpacity(0.2),
                blurRadius: 20, offset: const Offset(0, 8),
              )],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.local_hospital_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.hospitalName ?? 'Hospital', style: GoogleFonts.inter(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Blood donation needed', style: GoogleFonts.inter(color: Colors.white.withOpacity(0.5), fontSize: 13)),
                ])),
                if (isEmergency) Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.bolt_rounded, color: Colors.white, size: 13),
                    const SizedBox(width: 4),
                    Text('URGENT', style: GoogleFonts.inter(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                _StatChip(icon: Icons.water_drop_rounded, label: widget.bloodType ?? '?'),
                const SizedBox(width: 10),
                _StatChip(icon: Icons.schedule_rounded, label: widget.isEmergency ? 'Urgent' : 'Routine'),
                const SizedBox(width: 10),
                _StatChip(icon: Icons.badge_outlined, label: 'Match #${widget.matchId}'),
              ]),
            ]),
          ),
          const SizedBox(height: 24),

          Text('Details', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 12),
          ...[
            (Icons.business_outlined, 'Institution', widget.hospitalName ?? 'Hospital'),
            (Icons.calendar_today_outlined, 'When', 'Today · Immediately'),
            (Icons.verified_outlined, 'Match ID', '#${widget.matchId}'),
          ].map((e) => _DetailRow(icon: e.$1, label: e.$2, val: e.$3)),

          const SizedBox(height: 16),
          // Message hospital button
          if (widget.submitterUserId != null)
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.primary),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.message_outlined, size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text('Message ${widget.hospitalName ?? 'Hospital'}',
                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary)),
                ]),
              ),
            ),
          const SizedBox(height: 4),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: _submitting ? null : () => _respond('DECLINED'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(color: AppColors.lineLight, borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text('Decline', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.inkSecondary))),
              ),
            )),
            const SizedBox(width: 12),
            Expanded(child: GestureDetector(
              onTap: _submitting ? null : () => _respond('ACCEPTED'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: isEmergency ? AppColors.danger : AppColors.ink,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(
                    color: (isEmergency ? AppColors.danger : AppColors.dark).withOpacity(0.25),
                    blurRadius: 12, offset: const Offset(0, 4),
                  )],
                ),
                child: Center(child: _submitting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text('Accept & Go', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white))),
              ),
            )),
          ]),
        ]),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
      child: Column(children: [
        Icon(icon, color: Colors.white, size: 16),
        const SizedBox(height: 5),
        Text(label, style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    ));
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String val;
  const _DetailRow({required this.icon, required this.label, required this.val});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), boxShadow: AppShadows.sm),
      child: Row(children: [
        Icon(icon, size: 16, color: AppColors.inkTertiary),
        const SizedBox(width: 10),
        Text(label, style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary)),
        const Spacer(),
        Text(val, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
      ]),
    );
  }
}
