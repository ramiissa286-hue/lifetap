import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';

class VerificationCard extends StatefulWidget {
  final Map<String, dynamic> verification;
  final Future<void> Function(String docId, String status) onReview;

  const VerificationCard({
    super.key,
    required this.verification,
    required this.onReview,
  });

  @override
  State<VerificationCard> createState() => _VerificationCardState();
}

class _VerificationCardState extends State<VerificationCard> {
  bool _reviewing = false;

  String _timeAgo(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Future<void> _doReview(String status) async {
    setState(() => _reviewing = true);
    await widget.onReview(
      widget.verification['document_id'].toString(),
      status,
    );
    if (mounted) setState(() => _reviewing = false);
  }

  void _viewDocument(BuildContext context, String? filePath) async {
    // Use document_url (public URL) preferably
    final docUrl = widget.verification['document_url'] as String?;
    final urlToOpen = docUrl ?? filePath;

    if (urlToOpen == null ||
        urlToOpen.isEmpty ||
        urlToOpen == 'manual' ||
        !urlToOpen.startsWith('http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Document not available yet. Please ask the hospital to re-upload.',
          ),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final uri = Uri.parse(urlToOpen);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open document. URL: $urlToOpen'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _callSubmitter(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _emailSubmitter(String? email) async {
    if (email == null || email.isEmpty) return;
    // Use SENDTO scheme which works better on Android for email apps
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': 'LifeTap — Verification Follow-up'},
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Fallback: try without parameters
      final fallback = Uri.parse('mailto:$email');
      await launchUrl(fallback, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.verification;
    final status = v['status'] as String? ?? 'PENDING';
    final isPending = status == 'PENDING';
    final submittedAt =
        DateTime.tryParse(v['uploaded_at'] ?? '') ?? DateTime.now();
    final docType = v['doc_type'] as String? ?? '';
    final filePath = v['document_url'] as String? ?? v['file_path'] as String?;
    final phone = v['submitter_phone'] as String?;
    final email = v['submitter_email'] as String?;

    Color statusColor;
    Color statusBg;
    if (status == 'APPROVED') {
      statusColor = AppColors.success;
      statusBg = AppColors.successSoft;
    } else if (status == 'REJECTED') {
      statusColor = AppColors.danger;
      statusBg = AppColors.dangerSoft;
    } else {
      statusColor = AppColors.warning;
      statusBg = AppColors.warningSoft;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPending
              ? AppColors.warning.withValues(alpha: 0.3)
              : AppColors.line,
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
          // Header row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  docType.contains('BLOOD')
                      ? Icons.science_outlined
                      : Icons.local_hospital_outlined,
                  size: 22,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      v['submitter_name'] ?? 'Unknown',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      v['submitter_role'] ?? docType,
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
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Doc ID + time
          Row(
            children: [
              const Icon(
                Icons.badge_outlined,
                size: 13,
                color: AppColors.inkSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                'Doc #${v['document_id']}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.inkSecondary,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.access_time,
                size: 13,
                color: AppColors.inkSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                _timeAgo(submittedAt),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 12),

          // Contact + View Document row
          Row(
            children: [
              // View Document
              Expanded(
                child: GestureDetector(
                  onTap: () => _viewDocument(context, filePath),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'View Doc',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Call
              if (phone != null && phone.isNotEmpty)
                GestureDetector(
                  onTap: () => _callSubmitter(phone),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.successSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.call_outlined,
                      size: 18,
                      color: AppColors.success,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              // Email
              if (email != null && email.isNotEmpty)
                GestureDetector(
                  onTap: () => _emailSubmitter(email),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.warningSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.email_outlined,
                      size: 18,
                      color: AppColors.warning,
                    ),
                  ),
                ),
            ],
          ),

          // Approve/Reject buttons for pending
          if (isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.danger),
                      foregroundColor: AppColors.danger,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: _reviewing ? null : () => _doReview('REJECTED'),
                    child: Text(
                      'Reject',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _reviewing ? null : () => _doReview('APPROVED'),
                    child: _reviewing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Approve',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
