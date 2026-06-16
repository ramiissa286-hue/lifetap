import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/api_client.dart';
import '../data/auth_service.dart';
import 'login_screen.dart';

class HospitalDocumentUploadScreen extends StatefulWidget {
  final String role;
  const HospitalDocumentUploadScreen({super.key, required this.role});

  @override
  State<HospitalDocumentUploadScreen> createState() => _HospitalDocumentUploadScreenState();
}

class _HospitalDocumentUploadScreenState extends State<HospitalDocumentUploadScreen> {
  PlatformFile? _pickedFile;
  bool _submitting = false;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() => _pickedFile = result.files.first);
    }
  }

  Future<void> _submit() async {
    if (_pickedFile == null || _pickedFile!.path == null) {
      _showError('Please select a document first');
      return;
    }
    setState(() => _submitting = true);
    try {
      final docType = widget.role == 'BLOODBANK' ? 'BLOODBANK_LICENSE' : 'HOSPITAL_LICENSE';
      await AuthService.submitVerificationDocument(
        docType: docType,
        filePath: _pickedFile!.path!,
        fileName: _pickedFile!.name,
      );
      if (!mounted) return;
      _showSuccessDialog();
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Failed to upload document. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_outline, color: AppColors.success, size: 48),
          ),
          const SizedBox(height: 16),
          Text('Document Submitted!',
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 8),
          Text(
            'Your verification document has been submitted. An admin will review it shortly.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            child: const Text('Back to Login'),
          ),
        ]),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.inter()),
      backgroundColor: AppColors.danger,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _skip() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Verification Document'),
        leading: const SizedBox.shrink(),
        actions: [
          TextButton(
            onPressed: _skip,
            child: Text('Cancel', style: GoogleFonts.inter(color: AppColors.inkSecondary, fontSize: 14)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryMid]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.upload_file_outlined, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Upload Document', style: GoogleFonts.inter(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                  Text('Required for admin verification', style: GoogleFonts.inter(color: Colors.white70, fontSize: 13)),
                ])),
              ]),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.warning.withOpacity(0.3)),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline, color: AppColors.warning, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Accepted Documents', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 6),
                  Text(
                    '• Hospital / clinic registration certificate\n'
                    '• Ministry of Health license\n'
                    '• Official government-issued operating permit\n\n'
                    'Accepted formats: PDF, JPG, PNG',
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary, height: 1.6),
                  ),
                ])),
              ]),
            ),
            const SizedBox(height: 28),
            Text('Select Document', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _pickFile,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _pickedFile != null ? AppColors.primary : AppColors.line,
                    width: _pickedFile != null ? 1.5 : 1,
                  ),
                ),
                child: Column(children: [
                  Icon(
                    _pickedFile != null ? Icons.insert_drive_file_outlined : Icons.cloud_upload_outlined,
                    size: 36,
                    color: _pickedFile != null ? AppColors.primary : AppColors.inkTertiary,
                  ),
                  const SizedBox(height: 10),
                  if (_pickedFile != null) ...[
                    Text(_pickedFile!.name,
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    Text(
                      '${(_pickedFile!.size / 1024).toStringAsFixed(1)} KB — tap to change',
                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary),
                    ),
                  ] else ...[
                    Text('Tap to browse files',
                        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink)),
                    const SizedBox(height: 4),
                    Text('PDF, JPG, or PNG up to 10 MB',
                        style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
                  ],
                ]),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: (_submitting || _pickedFile == null) ? null : _submit,
              child: _submitting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Submit Document'),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: _skip,
                child: Text('Cancel',
                    style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
