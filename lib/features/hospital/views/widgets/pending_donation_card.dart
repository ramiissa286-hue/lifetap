import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/blood_type_badge.dart';
import '../../data/hospital_service.dart';

class PendingDonationCard extends StatelessWidget {
  final Map<String, dynamic> donation;
  final VoidCallback onConfirmed;

  const PendingDonationCard({super.key, required this.donation, required this.onConfirmed});

  @override
  Widget build(BuildContext context) {
    final donationId = donation['donation_id']?.toString() ?? '';
    final bloodType = '${donation['blood_type'] ?? '?'}${donation['rh_factor'] ?? ''}';
    final status = donation['status'] as String? ?? 'PENDING';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primarySoft,
          child: Text(bloodType, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Donation #$donationId', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink)),
          Text(status, style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
        ])),
        BloodTypeBadge(type: bloodType, size: 32),
        const SizedBox(width: 10),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () async {
            await HospitalService.completeDonation(donationId);
            onConfirmed();
          },
          child: Text('Confirm', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}
