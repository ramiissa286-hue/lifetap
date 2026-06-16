import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/blood_type_badge.dart';
import '../../../core/widgets/urgency_pill.dart';
import '../../../core/services/api_client.dart';
import '../data/hospital_service.dart';
import '../../tracking/views/live_tracking_screen.dart';
import 'widgets/matched_donor_card.dart';

class MatchedDonorsScreen extends StatefulWidget {
  final String requestId;
  final String bloodType;
  final int unitsNeeded;
  final bool isEmergency;

  const MatchedDonorsScreen({
    super.key,
    required this.requestId,
    required this.bloodType,
    required this.unitsNeeded,
    required this.isEmergency,
  });

  @override
  State<MatchedDonorsScreen> createState() => _MatchedDonorsScreenState();
}

class _MatchedDonorsScreenState extends State<MatchedDonorsScreen> {
  List<dynamic> _matches = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    setState(() { _loading = true; _error = null; });
    try {
      final matches = await HospitalService.getMatches(widget.requestId);
      if (mounted) setState(() { _matches = matches; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = 'Cannot connect to server'; _loading = false; });
    }
  }

  // Show message dialog and send notification to donor
  Future<void> _showMessageDialog(String donorId) async {
    final controller = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Send Message to Donor', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Write your message here...',
            hintStyle: GoogleFonts.inter(color: AppColors.inkTertiary),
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
            'receiver_id': donorId,
            'notif_type': 'SYSTEM_ALERT',
            'title': 'Message from Hospital',
            'message': controller.text.trim(),
          }),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Message sent to donor', style: GoogleFonts.inter()),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ));
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Failed to send message'),
            behavior: SnackBarBehavior.floating,
          ));
        }
      }
    }
  }

  // Show call options dialog
  void _showCallOptions(String? phone, String donorId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 36, height: 4,
            decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Text('Contact Donor', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),

          // Phone Call
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.call_rounded, color: AppColors.primary),
            ),
            title: Text('Phone Call', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
            subtitle: Text(
              phone != null && phone.isNotEmpty
                ? phone
                : 'Available for emergency requests only',
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary),
            ),
            onTap: () async {
              Navigator.pop(context);
              if (phone != null && phone.isNotEmpty) {
                final uri = Uri(scheme: 'tel', path: phone);
                if (await canLaunchUrl(uri)) {
                  launchUrl(uri);
                }
              } else {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Phone number only available for emergency accepted requests',
                      style: GoogleFonts.inter(),
                    ),
                    backgroundColor: AppColors.warning,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 8),

          // In-App Message — actually opens message dialog
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.message_rounded, color: AppColors.success),
            ),
            title: Text('In-App Message', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
            subtitle: Text('Send a notification to the donor', style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
            onTap: () {
              Navigator.pop(context);
              Future.delayed(const Duration(milliseconds: 300), () {
                _showMessageDialog(donorId);
              });
            },
          ),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }

  // Mark donation as fulfilled
  Future<void> _markFulfilled(Map<String, dynamic> match) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Confirm Donation', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        content: Text(
          'Has Donor #${match['donor_id']} arrived and completed the donation? '
          'This will mark the request as fulfilled and update the donor\'s eligibility.',
          style: GoogleFonts.inter(color: AppColors.inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppColors.inkSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final matchId = match['match_id']?.toString();
      if (matchId == null) throw Exception('Match ID not found');

      final completeRes = await http.patch(
        Uri.parse('$kBaseUrl/donations/match/$matchId/fulfill'),
        headers: apiHeaders,
        body: jsonEncode({}),
      );

      if (completeRes.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Donation confirmed! Request marked as fulfilled.', style: GoogleFonts.inter()),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ));
          _loadMatches();
        }
      } else {
        final err = jsonDecode(completeRes.body);
        throw Exception(err['message'] ?? 'Failed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e', style: GoogleFonts.inter()),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }


  Future<void> _runMatching() async {
    setState(() => _loading = true);
    try {
      await HospitalService.runMatching(widget.requestId);
      await _loadMatches();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.message, style: GoogleFonts.inter()),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Matched Donors'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.map_outlined, size: 16, color: AppColors.primary),
            label: Text('Map', style: GoogleFonts.inter(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveTrackingScreen())),
          ),
        ],
      ),
      body: Column(children: [
        // Request summary
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: widget.isEmergency ? AppColors.danger.withOpacity(0.06) : AppColors.primarySoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.isEmergency ? AppColors.danger.withOpacity(0.3) : AppColors.primary.withOpacity(0.2),
            ),
          ),
          child: Row(children: [
            BloodTypeBadge(type: widget.bloodType, size: 44),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${widget.unitsNeeded} units of ${widget.bloodType} needed',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text('${_matches.length} donors matched',
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
            ])),
            UrgencyPill(isEmergency: widget.isEmergency),
          ]),
        ),

        if (!_loading && _matches.isEmpty && _error == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.search_rounded, size: 18),
              label: Text('Find Matching Donors', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              onPressed: _runMatching,
            ),
          ),

        Expanded(child: _buildBody()),
      ]),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
      const SizedBox(height: 12),
      Text(_error!, style: GoogleFonts.inter(color: AppColors.inkSecondary)),
      const SizedBox(height: 16),
      ElevatedButton(onPressed: _loadMatches, child: const Text('Retry')),
    ]));
    if (_matches.isEmpty) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.people_outline, size: 56, color: AppColors.inkTertiary),
      const SizedBox(height: 12),
      Text('No donors matched yet', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.inkSecondary)),
      const SizedBox(height: 8),
      Text('Tap "Find Matching Donors" to run the algorithm', style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkTertiary),
        textAlign: TextAlign.center),
    ]));

    return RefreshIndicator(
      onRefresh: _loadMatches,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: _matches.length,
        itemBuilder: (_, i) {
          final m = _matches[i] as Map<String, dynamic>;
          final donorId = m['donor_id']?.toString() ?? '';
          return MatchedDonorCard(
            match: m,
            rank: i + 1,
            isEmergency: widget.isEmergency,
            onMessage: () => _showMessageDialog(donorId),
            onTrack: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => LiveTrackingScreen(
                donorId: donorId,
                donorName: 'Donor #$donorId',
              ),
            )),
            onFulfilled: () => _markFulfilled(m),
          );
        },
      ),
    );
  }
}
