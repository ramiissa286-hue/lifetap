import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../../core/theme/app_theme.dart';
import '../../../core/services/api_client.dart';

class HospitalNotificationsScreen extends StatefulWidget {
  const HospitalNotificationsScreen({super.key});

  @override
  State<HospitalNotificationsScreen> createState() => _HospitalNotificationsScreenState();
}

class _HospitalNotificationsScreenState extends State<HospitalNotificationsScreen> {
  List<dynamic> _notifications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await http.get(
        Uri.parse('$kBaseUrl/notifications'),
        headers: apiHeaders,
      );
      final data = jsonDecode(res.body);
      final all = (data['notifications'] as List<dynamic>?) ?? [];
      if (mounted) setState(() {
        _notifications = all;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markRead(String id) async {
    try {
      await http.patch(
        Uri.parse('$kBaseUrl/notifications/$id/read'),
        headers: apiHeaders,
      );
      await _load();
    } catch (_) {}
  }

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'SYSTEM_ALERT': return AppColors.primary;
      case 'REQUEST_RESPONSE': return AppColors.success;
      case 'VERIFICATION_UPDATE': return AppColors.warning;
      default: return AppColors.inkSecondary;
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'SYSTEM_ALERT': return Icons.message_rounded;
      case 'REQUEST_RESPONSE': return Icons.check_circle_outline;
      case 'VERIFICATION_UPDATE': return Icons.verified_outlined;
      default: return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = _notifications.where((n) => n['status'] == 'SENT').length;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            color: AppColors.surface,
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Messages & Alerts',
                  style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
                Text('$unread unread',
                  style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary)),
              ])),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: AppColors.inkSecondary),
                onPressed: _load,
              ),
            ]),
          ),

          // List
          Expanded(child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _notifications.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.mark_email_read_outlined, size: 48, color: AppColors.line),
                  const SizedBox(height: 12),
                  Text('No messages yet', style: GoogleFonts.inter(
                    fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.inkSecondary)),
                ]))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _notifications.length,
                    itemBuilder: (_, i) {
                      final n = _notifications[i] as Map<String, dynamic>;
                      final isUnread = n['status'] == 'SENT';
                      final type = n['notif_type'] as String? ?? '';
                      final createdAt = DateTime.tryParse(n['created_at'] ?? '') ?? DateTime.now();
                      final color = _typeColor(type);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isUnread ? color.withValues(alpha: 0.04) : AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isUnread ? color.withValues(alpha: 0.3) : AppColors.line),
                          boxShadow: [BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6, offset: const Offset(0, 2))],
                        ),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(_typeIcon(type), size: 18, color: color),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text(n['title'] ?? 'Notification',
                                style: GoogleFonts.inter(
                                  fontSize: 14, fontWeight: FontWeight.w700,
                                  color: AppColors.ink))),
                              if (isUnread)
                                Container(
                                  width: 8, height: 8,
                                  decoration: BoxDecoration(
                                    color: color, shape: BoxShape.circle),
                                ),
                            ]),
                            const SizedBox(height: 4),
                            Text(n['message'] ?? '',
                              style: GoogleFonts.inter(
                                fontSize: 13, color: AppColors.inkSecondary)),
                            const SizedBox(height: 6),
                            Row(children: [
                              Text(_ago(createdAt),
                                style: GoogleFonts.inter(
                                  fontSize: 11, color: AppColors.inkTertiary)),
                              const Spacer(),
                              if (isUnread)
                                GestureDetector(
                                  onTap: () => _markRead(n['notification_id'].toString()),
                                  child: Text('Mark Read',
                                    style: GoogleFonts.inter(
                                      fontSize: 11, fontWeight: FontWeight.w600,
                                      color: color)),
                                ),
                            ]),
                          ])),
                        ]),
                      );
                    },
                  ),
                ),
          ),
        ]),
      ),
    );
  }
}
