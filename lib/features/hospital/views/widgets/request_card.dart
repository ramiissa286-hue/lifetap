import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/blood_type_badge.dart';
import '../../../../core/widgets/urgency_pill.dart';

class RequestCard extends StatelessWidget {
  final Map<String, dynamic> request;
  final VoidCallback onTap;

  const RequestCard({super.key, required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final bloodType = '${r['blood_type']}${r['rh_factor']}';
    final isEmergency = r['urgency'] == 'EMERGENCY';
    final createdAt = DateTime.tryParse(r['created_at'] ?? '') ?? DateTime.now();
    final status = r['status'] as String? ?? 'OPEN';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        BloodTypeBadge(type: bloodType, size: 46),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            UrgencyPill(isEmergency: isEmergency),
            const SizedBox(width: 8),
            Text('${r['units_needed']} units', style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
            const SizedBox(width: 8),
            _StatusBadge(status: status),
          ]),
          const SizedBox(height: 5),
          Text('Request #${r['request_id']}', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink, letterSpacing: -0.2)),
          const SizedBox(height: 2),
          Text(_ago(createdAt), style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkTertiary)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.inkTertiary),
      ]),
    );
  }

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final map = {
      'OPEN': (AppColors.success, AppColors.successSoft),
      'MATCHING': (AppColors.warning, AppColors.warningSoft),
      'FULFILLED': (AppColors.inkSecondary, AppColors.lineLight),
      'EXPIRED': (AppColors.danger, AppColors.dangerSoft),
      'CANCELLED': (AppColors.inkSecondary, AppColors.lineLight),
    };
    final (color, bg) = map[status] ?? (AppColors.inkSecondary, AppColors.lineLight);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(status, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
    );
  }
}
