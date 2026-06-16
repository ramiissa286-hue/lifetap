import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/blood_type_badge.dart';

class StockCard extends StatelessWidget {
  final Map<String, dynamic> item;

  const StockCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final units = (item['units_available'] as num?)?.toInt() ?? 0;
    final bloodType = '${item['blood_type']}${item['rh_factor']}';
    final String stockStatus;
    final Color color;
    if (units < 5) {
      stockStatus = 'Critical';
      color = AppColors.danger;
    } else if (units < 15) {
      stockStatus = 'Low';
      color = AppColors.warning;
    } else {
      stockStatus = 'Good';
      color = AppColors.success;
    }
    const maxUnits = 60;
    final pct = (units / maxUnits).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: stockStatus == 'Critical'
              ? AppColors.danger.withValues(alpha: 0.3)
              : AppColors.line,
        ),
      ),
      child: Row(
        children: [
          BloodTypeBadge(type: bloodType, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$units units available',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        stockStatus,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 6,
                    backgroundColor: color.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
