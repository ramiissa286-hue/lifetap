import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

// ── Urgency pill ─────────────────────────────────────────────────────────────
class UrgencyPill extends StatelessWidget {
  final bool isEmergency;
  const UrgencyPill({super.key, required this.isEmergency});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: isEmergency ? AppColors.dangerSoft : AppColors.successSoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(isEmergency ? Icons.bolt_rounded : Icons.check_circle_outline,
            size: 11, color: isEmergency ? AppColors.danger : AppColors.success),
        const SizedBox(width: 4),
        Text(isEmergency ? 'Emergency' : 'Normal',
            style: GoogleFonts.inter(
              fontSize: 11, fontWeight: FontWeight.w600,
              color: isEmergency ? AppColors.danger : AppColors.success,
            )),
      ]),
    );
  }
}
