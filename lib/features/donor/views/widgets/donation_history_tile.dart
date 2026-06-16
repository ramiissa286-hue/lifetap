import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/blood_type_badge.dart';

class DonationHistoryTile extends StatelessWidget {
  final Map<String, dynamic> donation;

  const DonationHistoryTile({super.key, required this.donation});

  @override
  Widget build(BuildContext context) {
    final bloodType = '${donation['blood_type'] ?? '?'}${donation['rh_factor'] ?? ''}';
    final completedAt = DateTime.tryParse(donation['completed_at'] ?? donation['created_at'] ?? '');
    final dateStr = completedAt != null
        ? '${completedAt.day}/${completedAt.month}/${completedAt.year}'
        : '—';
    final status = donation['status'] as String? ?? 'COMPLETED';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), boxShadow: AppShadows.sm),
      child: Row(children: [
        BloodTypeBadge(type: bloodType, size: 36),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Donation #${donation['donation_id'] ?? ''}',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
          const SizedBox(height: 2),
          Text(dateStr, style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: status == 'COMPLETED' ? AppColors.successSoft : AppColors.warningSoft,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(status, style: GoogleFonts.inter(
            fontSize: 11,
            color: status == 'COMPLETED' ? AppColors.success : AppColors.warning,
            fontWeight: FontWeight.w600,
          )),
        ),
      ]),
    );
  }
}
