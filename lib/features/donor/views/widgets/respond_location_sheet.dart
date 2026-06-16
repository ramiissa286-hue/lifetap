import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';

class RespondLocationSheet extends StatelessWidget {
  final VoidCallback onAllow;
  final VoidCallback onCancel;

  const RespondLocationSheet({super.key, required this.onAllow, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 24),
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(20)),
          child: const Icon(Icons.location_on_rounded, color: AppColors.warning, size: 30),
        ),
        const SizedBox(height: 16),
        Text('Share your location?', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink, letterSpacing: -0.4)),
        const SizedBox(height: 8),
        Text(
          'We\'ll share your real-time location with the hospital during this donation only.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 14, color: AppColors.inkSecondary, height: 1.5),
        ),
        const SizedBox(height: 20),
        ...[
          (Icons.location_on_outlined, 'Location shared only with requesting hospital'),
          (Icons.timer_outlined, 'Automatically stops after donation'),
          (Icons.lock_outline_rounded, 'End-to-end encrypted'),
        ].map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(8)),
              child: Icon(e.$1, size: 14, color: AppColors.success),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(e.$2, style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary))),
          ]),
        )),
        const SizedBox(height: 24),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: onAllow,
          child: const Text('Allow & Accept Request'),
        )),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: TextButton(
          onPressed: onCancel,
          child: Text('Cancel', style: GoogleFonts.inter(color: AppColors.inkSecondary)),
        )),
      ]),
    );
  }
}
