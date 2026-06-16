import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';

class MatchedDonorCard extends StatelessWidget {
  final Map<String, dynamic> match;
  final int rank;
  final bool isEmergency;
  final VoidCallback onTrack;
  final VoidCallback onMessage;
  final VoidCallback onFulfilled;

  const MatchedDonorCard({
    super.key,
    required this.match,
    required this.rank,
    this.isEmergency = false,
    required this.onTrack,
    required this.onMessage,
    required this.onFulfilled,
  });

  @override
  Widget build(BuildContext context) {
    final status = (match['status'] as String?) ?? 'SENT';
    final isAccepted = status == 'ACCEPTED';
    final isPending = status == 'SENT';
    final donorId = match['donor_id']?.toString() ?? '?';
    final score = (match['score'] as num?)?.toStringAsFixed(1) ?? '0.0';
    final phone = match['phone'] as String?;
    final hasPhone = phone != null && phone.isNotEmpty;

    Color statusColor;
    Color statusBg;
    if (isAccepted) {
      statusColor = AppColors.success;
      statusBg = AppColors.successSoft;
    } else if (status == 'DECLINED') {
      statusColor = AppColors.danger;
      statusBg = AppColors.dangerSoft;
    } else {
      statusColor = AppColors.warning;
      statusBg = AppColors.warningSoft;
    }

    String statusLabel;
    if (isAccepted) {
      statusLabel = 'Accepted';
    } else if (isPending)
      statusLabel = 'Pending';
    else
      statusLabel = 'Declined';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAccepted
              ? AppColors.success.withValues(alpha: 0.3)
              : AppColors.line.withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────────
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: isPending
                    ? AppColors.primarySoft
                    : (isAccepted
                          ? AppColors.successSoft
                          : AppColors.lineLight),
                child: Text(
                  '#$rank',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isPending
                        ? AppColors.primary
                        : (isAccepted
                              ? AppColors.success
                              : AppColors.inkSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Donor #$donorId',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Match score: $score',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),

          // ── Emergency phone card ───────────────────────────────────────
          if (isEmergency && isAccepted) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: hasPhone ? AppColors.successSoft : AppColors.lineLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasPhone
                      ? AppColors.success.withValues(alpha: 0.3)
                      : AppColors.line,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    hasPhone
                        ? Icons.phone_rounded
                        : Icons.phone_disabled_rounded,
                    size: 16,
                    color: hasPhone
                        ? AppColors.success
                        : AppColors.inkSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      hasPhone
                          ? (phone ?? '')
                          : 'Donor has not shared phone number',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: hasPhone
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: hasPhone
                            ? AppColors.success
                            : AppColors.inkSecondary,
                      ),
                    ),
                  ),
                  if (hasPhone)
                    GestureDetector(
                      onTap: () async {
                        final p = phone ?? '';
                        final uri = Uri(scheme: 'tel', path: p);
                        if (await canLaunchUrl(uri)) await launchUrl(uri);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Call',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],

          // ── Emergency awaiting ─────────────────────────────────────────
          if (isEmergency && isPending) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Awaiting donor response...',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ── Divider ────────────────────────────────────────────────────
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 14),

          // ── PENDING buttons: Message + Track ───────────────────────────
          if (isPending)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: onMessage,
                    child: Text(
                      'Message',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: onTrack,
                    child: Text(
                      'Track',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),

          // ── ACCEPTED buttons: Message + Track + Fulfill ────────────────
          if (isAccepted) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: onMessage,
                    child: Text(
                      'Message',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: onTrack,
                    child: Text(
                      'Track',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: onFulfilled,
                child: Text(
                  'Mark as Fulfilled',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
