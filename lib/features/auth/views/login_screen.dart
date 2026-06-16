import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/services/api_client.dart';
import '../data/auth_service.dart';
import '../../donor/views/donor_home_screen.dart';
import '../../hospital/views/hospital_dashboard_screen.dart';
import '../../admin/views/admin_dashboard_screen.dart';
import 'donor_register_screen.dart';
import 'hospital_register_screen.dart';
import 'widgets/role_switcher.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  int _role = 0;
  bool _obscure = true;
  bool _loading = false;

  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter email and password');
      return;
    }

    setState(() => _loading = true);

    try {
      await AuthService.login(email, password);

      if (!mounted) return;

      final role = AuthState.role;
      Widget screen;

      if (role == 'DONOR') {
        screen = const DonorHomeScreen();
      } else if (role == 'HOSPITAL' || role == 'BLOODBANK') {
        screen = const HospitalDashboardScreen();
      } else if (role == 'ADMIN') {
        screen = const AdminDashboardScreen();
      } else {
        _showError('Unknown account role: $role');
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => screen),
      );
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Cannot connect to server. Check your network.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openForgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(
          initialEmail: _emailCtrl.text.trim(),
        ),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.inter()),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero
            Container(
              height: 300,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.dark,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -60,
                    right: -60,
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withOpacity(0.15),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -30,
                    left: -30,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primaryMid.withOpacity(0.08),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withOpacity(0.4),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.water_drop_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'LifeTap',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Connecting donors with those in need',
                            style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(0.45),
                              fontSize: 14,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Form
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back',
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sign in to continue',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 28),

                  RoleSwitcher(
                    selectedIndex: _role,
                    labels: const ['Donor', 'Hospital', 'Admin'],
                    onChanged: (i) => setState(() => _role = i),
                  ),
                  const SizedBox(height: 24),

                  AppField(
                    label: 'Email',
                    hint: 'you@example.com',
                    icon: Icons.mail_outline_rounded,
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 14),

                  AppField(
                    label: 'Password',
                    hint: '••••••••',
                    icon: Icons.lock_outline_rounded,
                    controller: _passCtrl,
                    obscure: _obscure,
                    trailing: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 17,
                      ),
                      color: AppColors.inkTertiary,
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _openForgotPassword,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Forgot Password?',
                        style: GoogleFonts.inter(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  ElevatedButton(
                    onPressed: _loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      shadowColor: Colors.transparent,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Sign in',
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),

                  const SizedBox(height: 28),

                  if (_role == 0)
                    _registerLink(
                      'New donor?',
                      'Create account',
                      const DonorRegisterScreen(),
                    ),

                  if (_role == 1)
                    _registerLink(
                      'New hospital?',
                      'Register here',
                      const HospitalRegisterScreen(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _registerLink(String pre, String cta, Widget screen) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          pre,
          style: GoogleFonts.inter(
            color: AppColors.inkSecondary,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => screen),
          ),
          child: Text(
            cta,
            style: GoogleFonts.inter(
              color: AppColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordScreen({
    super.key,
    this.initialEmail = '',
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  bool _sendingCode = false;
  bool _resetting = false;
  bool _codeSent = false;
  bool _obscureNewPassword = true;

  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _emailCtrl.text = widget.initialEmail;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _newPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendResetCode() async {
    final email = _emailCtrl.text.trim();

    if (email.isEmpty) {
      _showError('Please enter your email');
      return;
    }

    setState(() => _sendingCode = true);

    try {
      await AuthService.forgotPassword(email);

      if (!mounted) return;

      setState(() => _codeSent = true);
      _showSuccess('Reset code sent. Check your email.');
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Cannot connect to server. Check your network.');
    } finally {
      if (mounted) setState(() => _sendingCode = false);
    }
  }

Future<void> _resetPassword() async {
  final email = _emailCtrl.text.trim();
  final otp = _codeCtrl.text.trim();
  final newPassword = _newPasswordCtrl.text;

  if (email.isEmpty || otp.isEmpty || newPassword.isEmpty) {
    _showError('Email, reset code, and new password are required.');
    return;
  }

  if (!email.contains('@') || !email.contains('.')) {
    _showError('Please enter a valid email address.');
    return;
  }

  if (otp.length != 6 || int.tryParse(otp) == null) {
    _showError('Please enter the 6-digit code from your email.');
    return;
  }

  if (newPassword.length < 8) {
    _showError('Password must be at least 8 characters.');
    return;
  }

  setState(() => _resetting = true);

  try {
    // Step 1: verify the OTP
    await AuthService.verifyOtp(email: email, otp: otp);

    // Step 2: reset the password
    await AuthService.resetPassword(
      email: email,
      otp: otp,
      newPassword: newPassword,
    );

    if (!mounted) return;

    _showSuccess('Password reset successfully. Please login.');
    Navigator.pop(context);
  } on ApiException catch (e) {
    _showError(e.message);
  } catch (_) {
    _showError('Cannot connect to server. Check your network.');
  } finally {
    if (mounted) setState(() => _resetting = false);
  }
}
  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.inter()),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.inter()),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'Forgot Password',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        backgroundColor: AppColors.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.ink),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reset your password',
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter your email address and we will send you a reset code.',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.inkSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),

            AppField(
              label: 'Email',
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
            ),

            const SizedBox(height: 16),

            ElevatedButton(
              onPressed: _sendingCode ? null : _sendResetCode,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.ink,
                shadowColor: Colors.transparent,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _sendingCode
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _codeSent ? 'Resend Code' : 'Send Reset Code',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
            ),

            if (_codeSent) ...[
              const SizedBox(height: 28),

              AppField(
                label: 'Reset Code',
                hint: 'Enter 6-digit code',
                icon: Icons.pin_outlined,
                controller: _codeCtrl,
                keyboardType: TextInputType.number,
              ),

              const SizedBox(height: 14),

              AppField(
                label: 'New Password',
                hint: 'At least 8 characters',
                icon: Icons.lock_outline_rounded,
                controller: _newPasswordCtrl,
                obscure: _obscureNewPassword,
                trailing: IconButton(
                  icon: Icon(
                    _obscureNewPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 17,
                  ),
                  color: AppColors.inkTertiary,
                  onPressed: () {
                    setState(() {
                      _obscureNewPassword = !_obscureNewPassword;
                    });
                  },
                ),
              ),

              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _resetting ? null : _resetPassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shadowColor: Colors.transparent,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _resetting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Reset Password',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}