import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

// ── Blood type badge ─────────────────────────────────────────────────────────
class BloodTypeBadge extends StatelessWidget {
  final String type;
  final double size;

  const BloodTypeBadge({super.key, required this.type, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Center(
        child: Text(type, style: GoogleFonts.inter(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.32,
          letterSpacing: -0.5,
        )),
      ),
    );
  }
}
