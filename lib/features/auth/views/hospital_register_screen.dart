import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/services/api_client.dart';
import '../data/auth_service.dart';
import 'hospital_document_upload_screen.dart';

class HospitalRegisterScreen extends StatefulWidget {
  const HospitalRegisterScreen({super.key});

  @override
  State<HospitalRegisterScreen> createState() => _HospitalRegisterScreenState();
}

class _HospitalRegisterScreenState extends State<HospitalRegisterScreen> {
  String _type = 'Hospital';
  final _types = ['Hospital'];
  bool _submitting = false;

  // Email real-time check
  final _emailFocus = FocusNode();
  String? _emailError;
  bool _checkingEmail = false;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(() {
      if (!_emailFocus.hasFocus) _checkEmailExists();
    });
  }

  Future<void> _checkEmailExists() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) return;
    setState(() { _checkingEmail = true; _emailError = null; });
    try {
      final res = await http.post(
        Uri.parse('$kBaseUrl/users/check-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );
      if (res.statusCode == 409) {
        setState(() => _emailError = 'This email is already registered.');
      } else {
        setState(() => _emailError = null);
      }
    } catch (_) {}
    finally {
      if (mounted) setState(() => _checkingEmail = false);
    }
  }

  @override
  void dispose() {
    _emailFocus.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  String get _apiRole {
    return 'HOSPITAL';
  }

  String? _validatePassword(String password) {
    if (password.length < 8) return 'Password must be at least 8 characters.';
    if (!password.contains(RegExp(r'[A-Z]'))) return 'Password must include at least one uppercase letter.';
    if (!password.contains(RegExp(r'[a-z]'))) return 'Password must include at least one lowercase letter.';
    if (!password.contains(RegExp(r'[0-9]'))) return 'Password must include at least one number.';
    if (!password.contains(RegExp(r'[!@#\$%^&*()_+\-=\[\]{};:"\|,.<>\/?]'))) {
      return 'Password must include at least one special character (e.g. @#\$%).';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.isEmpty || _emailCtrl.text.isEmpty || _passCtrl.text.isEmpty) {
      _showError('Please fill in all required fields');
      return;
    }
    if (_passCtrl.text != _confirmPassCtrl.text) {
      _showError('Passwords do not match');
      return;
    }
    final passError = _validatePassword(_passCtrl.text);
    if (passError != null) {
      _showError(passError);
      return;
    }
    setState(() => _submitting = true);
    try {
      await AuthService.registerHospital(
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        password: _passCtrl.text,
        role: _apiRole,
      );
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_outline, color: AppColors.success, size: 48),
            ),
            const SizedBox(height: 16),
            Text('Registration Submitted!', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
            const SizedBox(height: 8),
            Text(
              'Your registration is pending admin verification. You will receive a notification once approved.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // close dialog
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HospitalDocumentUploadScreen(role: _apiRole),
                  ),
                );
              },
              child: const Text('Upload Document'),
            ),
          ]),
        ),
      );
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Cannot connect to server. Check your network.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.inter()),
      backgroundColor: AppColors.danger,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Institution Registration'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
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
                  child: const Icon(Icons.local_hospital, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Institution Account', style: GoogleFonts.inter(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                  Text('Subject to admin verification', style: GoogleFonts.inter(color: Colors.white70, fontSize: 13)),
                ])),
              ]),
            ),
            const SizedBox(height: 28),
            Text('Institution Type', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 10),
            Row(children: _types.map((t) {
              final sel = t == _type;
              return Expanded(child: GestureDetector(
                onTap: () => setState(() => _type = t),
                child: Container(
                  margin: EdgeInsets.only(right: t != _types.last ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: sel ? AppColors.primary : AppColors.line),
                  ),
                  child: Text(t, textAlign: TextAlign.center, style: GoogleFonts.inter(
                    fontSize: 12, fontWeight: FontWeight.w600,
                    color: sel ? Colors.white : AppColors.inkSecondary,
                  )),
                ),
              ));
            }).toList()),
            const SizedBox(height: 20),
            AppField(label: 'Institution Name', hint: 'City General Hospital', icon: Icons.business_outlined, controller: _nameCtrl),
            const SizedBox(height: 16),
            AppField(label: 'Official Email', hint: 'admin@hospital.com', icon: Icons.email_outlined,
              controller: _emailCtrl, keyboardType: TextInputType.emailAddress,
              focusNode: _emailFocus),
            if (_checkingEmail)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Row(children: [
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 8),
                  Text('Checking email...', style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
                ]),
              )
            else if (_emailError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Row(children: [
                  const Icon(Icons.error_outline, size: 14, color: AppColors.danger),
                  const SizedBox(width: 6),
                  Text(_emailError!, style: GoogleFonts.inter(fontSize: 12, color: AppColors.danger)),
                ]),
              ),
            const SizedBox(height: 16),
            AppField(label: 'Phone Number', hint: '+1 234 567 8900', icon: Icons.phone_outlined,
              controller: _phoneCtrl, keyboardType: TextInputType.phone),
            const SizedBox(height: 16),
            AppField(label: 'Password', hint: 'Min 8 characters', icon: Icons.lock_outline,
              controller: _passCtrl, obscure: true),
            const SizedBox(height: 16),
            AppField(label: 'Confirm Password', hint: 'Repeat password', icon: Icons.lock_outline,
              controller: _confirmPassCtrl, obscure: true),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Submit Registration'),
            ),
          ],
        ),
      ),
    );
  }
}
