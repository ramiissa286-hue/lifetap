import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

// ── Section header ───────────────────────────────────────────────────────────
class SectionLabel extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionLabel({super.key, required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: Text(title, style: GoogleFonts.inter(
        fontSize: 15, fontWeight: FontWeight.w700,
        color: AppColors.ink, letterSpacing: -0.2,
      ))),
      if (action != null)
        GestureDetector(
          onTap: onAction,
          child: Text(action!, style: GoogleFonts.inter(
            fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w500,
          )),
        ),
    ]);
  }
}
