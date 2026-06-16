import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/api_client.dart';
import '../data/donor_service.dart';
import 'donor_respond_screen.dart';

class DonorNotificationsScreen extends StatefulWidget {
  final bool embedded;
  const DonorNotificationsScreen({super.key, this.embedded = false});
  @override
  State<DonorNotificationsScreen> createState() => _DonorNotificationsScreenState();
}

class _DonorNotificationsScreenState extends State<DonorNotificationsScreen> {
  List<dynamic> _notifications = [];
  bool _loading = true;
  bool _hasPendingMatch = false; // true if donor has a SENT match
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        DonorService.getNotifications(),
        DonorService.getMyMatches(),
      ]);
      final items = results[0];
      final matches = results[1].cast<Map<String, dynamic>>();
      final hasPending = matches.any((m) => m['status'] == 'SENT' || m['status'] == 'NOTIFIED');
      if (mounted) setState(() {
        _notifications = items;
        _hasPendingMatch = hasPending;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = 'Cannot connect to server'; _loading = false; });
    }
  }

  Future<void> _markRead(String id) async {
    try {
      await DonorService.markNotificationRead(id);
      await _load();
    } catch (_) {}
  }

  Future<void> _openRequest(Map<String, dynamic> n) async {
    final notifId = n['notification_id']?.toString();
    // Don't mark as read here — only mark read after donor actually responds

    try {
      final matches = await DonorService.getMyMatches();
      // Show respond screen for any match that is not yet ACCEPTED or DECLINED
      final pending = matches.cast<Map<String, dynamic>>().where(
        (m) => m['status'] == 'SENT' || m['status'] == 'NOTIFIED'
      ).toList();
      if (pending.isEmpty || !mounted) {
        // Check if already accepted or declined
        final responded = matches.cast<Map<String, dynamic>>().where(
          (m) => m['status'] == 'ACCEPTED' || m['status'] == 'DECLINED'
        ).toList();
        if (mounted) {
          final status = responded.isNotEmpty ? responded.first['status'] : 'responded';
          final msg = status == 'ACCEPTED'
              ? 'You already accepted this request.'
              : status == 'DECLINED'
                  ? 'You already declined this request.'
                  : 'You have already responded to this request.';
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(msg),
            backgroundColor: status == 'ACCEPTED' ? AppColors.success : AppColors.inkSecondary,
            behavior: SnackBarBehavior.floating,
          ));
          // Mark as read since donor already responded
          if (notifId != null) DonorService.markNotificationRead(notifId).catchError((_) {});
          await _load();
        }
        return;
      }
      final m = pending.first;
      final bloodType = '${m['blood_type'] ?? '?'}${m['rh_factor'] ?? ''}';
      final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => DonorRespondScreen(
        matchId: m['match_id'].toString(),
        hospitalName: m['institution_name'] as String? ?? 'Hospital',
        bloodType: bloodType,
        isEmergency: (m['urgency'] as String? ?? '') == 'EMERGENCY',
        submitterUserId: m['submitter_user_id']?.toString(),
        hospitalLat: (m['hospital_lat'] as num?)?.toDouble(),
        hospitalLng: (m['hospital_lng'] as num?)?.toDouble(),
      )));

      // Mark notification as read only if donor responded (ACCEPTED or DECLINED)
      if ((result == 'ACCEPTED' || result == 'DECLINED') && notifId != null) {
        DonorService.markNotificationRead(notifId).catchError((_) {});
        await _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e is ApiException ? e.message : 'Could not load request details'),
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  String _notifTypeLabel(String type) {
    const map = {
      'REQUEST_ALERT': 'Blood Request',
      'VERIFICATION_UPDATE': 'Verification',
      'SYSTEM_ALERT': 'System',
    };
    return map[type] ?? type;
  }

  @override
  Widget build(BuildContext context) {
    final unread = _notifications.where((n) => n['status'] == 'SENT').length;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: widget.embedded ? null : AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, size: 16), onPressed: () => Navigator.pop(context)),
        title: const Text('Requests'),
      ),
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (widget.embedded) Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('Notifications', style: GoogleFonts.inter(
                  fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink, letterSpacing: -0.6,
                ))),
                if (unread > 0) Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
                  child: Text('$unread new', style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                IconButton(icon: const Icon(Icons.refresh, size: 20), onPressed: _load, color: AppColors.inkSecondary),
              ]),
              const SizedBox(height: 4),
              Text('Your donation requests and alerts', style: GoogleFonts.inter(fontSize: 14, color: AppColors.inkSecondary)),
              const SizedBox(height: 20),
            ]),
          ),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
      const SizedBox(height: 12),
      Text(_error!, style: GoogleFonts.inter(color: AppColors.inkSecondary)),
      const SizedBox(height: 16),
      ElevatedButton(onPressed: _load, child: const Text('Retry')),
    ]));
    if (_notifications.isEmpty) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.notifications_none_rounded, size: 56, color: AppColors.inkTertiary),
      const SizedBox(height: 12),
      Text('No notifications yet', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.inkSecondary)),
    ]));

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: _notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _buildCard(_notifications[i]),
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> n) {
    final isUnread = n['status'] == 'SENT';
    final notifType = n['notif_type'] as String? ?? '';
    final isRequest = notifType == 'REQUEST_ALERT';
    final createdAt = DateTime.tryParse(n['created_at'] ?? '') ?? DateTime.now();

    return GestureDetector(
      onTap: isRequest ? () => _openRequest(n) : null,
      child: Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.sm,
        border: isUnread
            ? Border.all(color: isRequest ? AppColors.danger.withOpacity(0.4) : AppColors.primary.withOpacity(0.3))
            : null,
      ),
      child: Column(children: [
        if (isRequest && isUnread)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: const BoxDecoration(
              color: AppColors.danger,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.bolt_rounded, color: Colors.white, size: 13),
              const SizedBox(width: 5),
              Text('BLOOD REQUEST · ACTION REQUIRED', style: GoogleFonts.inter(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5,
              )),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: isRequest ? AppColors.dangerSoft : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isRequest ? Icons.water_drop_rounded : Icons.notifications_rounded,
                color: isRequest ? AppColors.danger : AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n['title'] ?? _notifTypeLabel(notifType), style: GoogleFonts.inter(
                fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink, letterSpacing: -0.2,
              )),
              const SizedBox(height: 4),
              Text(n['message'] ?? '', style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
              const SizedBox(height: 4),
              Text(_ago(createdAt), style: GoogleFonts.inter(fontSize: 11, color: AppColors.inkTertiary)),
            ])),
            if (isRequest && _hasPendingMatch)
              GestureDetector(
                onTap: () => _openRequest(n),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(8)),
                  child: Text('Respond', style: GoogleFonts.inter(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              )
            else if (isRequest && !_hasPendingMatch)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(8)),
                child: Text('Responded', style: GoogleFonts.inter(color: AppColors.success, fontSize: 11, fontWeight: FontWeight.w600)),
              )
            else if (isUnread)
              GestureDetector(
                onTap: () => _markRead(n['notification_id'].toString()),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                  child: Text('Mark Read', style: GoogleFonts.inter(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: AppColors.lineLight, borderRadius: BorderRadius.circular(8)),
                child: Text('Read', style: GoogleFonts.inter(color: AppColors.inkTertiary, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
          ]),
        ),
        // Contact card for blood requests
        if (isRequest) ...[
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.danger.withOpacity(0.2)),
            ),
            child: Row(children: [
              const Icon(Icons.phone_in_talk_rounded, color: AppColors.danger, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Please contact us on',
                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.inkSecondary)),
                const SizedBox(height: 2),
                Text(
                  n['sender_phone'] != null && (n['sender_phone'] as String).isNotEmpty
                    ? n['sender_phone'] as String
                    : 'Contact info not available',
                  style: GoogleFonts.inter(
                    fontSize: 14, fontWeight: FontWeight.w800,
                    color: n['sender_phone'] != null ? AppColors.danger : AppColors.inkSecondary,
                  ),
                ),
              ])),
              if (n['sender_phone'] != null && (n['sender_phone'] as String).isNotEmpty)
                GestureDetector(
                  onTap: () async {
                    final uri = Uri(scheme: 'tel', path: n['sender_phone'] as String);
                    if (await canLaunchUrl(uri)) launchUrl(uri);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('Call', style: GoogleFonts.inter(
                      color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
            ]),
          ),
        ],
      ]),
    ));
  }

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }
}
