import 'dart:convert';
import 'dart:developer' as dev;
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/services/api_client.dart';
import '../data/auth_service.dart';
import 'widgets/blood_type_grid.dart';
import 'widgets/location_map_picker.dart';

class DonorRegisterScreen extends StatefulWidget {
  const DonorRegisterScreen({super.key});

  @override
  State<DonorRegisterScreen> createState() => _DonorRegisterScreenState();
}

class _DonorRegisterScreenState extends State<DonorRegisterScreen> {
  final _step = ValueNotifier(0);

  // Step 1 — Personal Info
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl  = TextEditingController();
  final _emailCtrl     = TextEditingController();
  final _phoneCtrl     = TextEditingController();

  // Step 1 extras — Gender & DOB
  String _selectedGender = 'PREFER_NOT_TO_SAY';
  DateTime? _selectedDob;
  final _dobCtrl = TextEditingController();

  // Step 2 — Blood Type
  String _selectedBlood = 'A+';
  final _bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  // Step 3 — Password
  final _passCtrl        = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _obscurePass    = true;
  bool _obscureConfirm = true;

  // Email check
  final _emailFocus = FocusNode();
  String? _emailError;
  bool _checkingEmail = false;

  // Step 4 — Location
  LatLng _selectedLocation = const LatLng(33.8938, 35.5018); // Beirut default
  bool _loadingGps  = false;
  bool _submitting  = false;
  final MapController _mapController = MapController();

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
    } catch (_) {
      // silent fail — backend will catch it on submit
    } finally {
      if (mounted) setState(() => _checkingEmail = false);
    }
  }

  @override
  void dispose() {
    _emailFocus.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _dobCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  // ── GPS helper ────────────────────────────────────────────────────────────

  Future<void> _detectGps() async {
    setState(() => _loadingGps = true);
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        _showError('Location permission denied');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final ll  = LatLng(pos.latitude, pos.longitude);
      setState(() => _selectedLocation = ll);
      _mapController.move(ll, 15);
    } catch (_) {
      _showError('Could not get GPS location');
    } finally {
      if (mounted) setState(() => _loadingGps = false);
    }
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    final bt = bloodTypeFromDisplay(_selectedBlood);
    final rh = rhFactorFromDisplay(_selectedBlood);
    dev.log('[REGISTER] Submitting: name="${_firstNameCtrl.text.trim()} ${_lastNameCtrl.text.trim()}" email="${_emailCtrl.text.trim()}" phone="${_phoneCtrl.text.trim()}" blood=$bt$rh lat=${_selectedLocation.latitude} lng=${_selectedLocation.longitude}');
    setState(() => _submitting = true);
    try {
      await AuthService.registerDonor(
        firstName: _firstNameCtrl.text.trim(),
        lastName:  _lastNameCtrl.text.trim(),
        email:     _emailCtrl.text.trim(),
        phone:     _phoneCtrl.text.trim(),
        password:  _passCtrl.text,
        bloodType: bt,
        rhFactor:  rh,
        gender:    _selectedGender,
        dob:       _selectedDob != null
            ? '${_selectedDob!.year}-${_selectedDob!.month.toString().padLeft(2, '0')}-${_selectedDob!.day.toString().padLeft(2, '0')}'
            : '1990-01-01',
        lat: _selectedLocation.latitude,
        lng: _selectedLocation.longitude,
      );
      dev.log('[REGISTER] Success!');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Account created! Welcome to LifeTap 🎉', style: GoogleFonts.inter()),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      Navigator.popUntil(context, (r) => r.isFirst);
    } on ApiException catch (e) {
      dev.log('[REGISTER] ApiException: ${e.statusCode} — ${e.message}');
      _showError(e.message);
    } catch (e) {
      dev.log('[REGISTER] Unknown error: $e');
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

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Create Account'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () {
            if (_step.value > 0) {
              _step.value--;
            } else {
              Navigator.pop(context);
            }
          },
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: ValueListenableBuilder(
            valueListenable: _step,
            builder: (_, val, __) => LinearProgressIndicator(
              value: (val + 1) / 4,
              backgroundColor: AppColors.line,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
        ),
      ),
      body: ValueListenableBuilder(
        valueListenable: _step,
        builder: (_, val, __) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: KeyedSubtree(
              key: ValueKey(val),
              child: switch (val) {
                0 => _buildStep1(),
                1 => _buildStep2(),
                2 => _buildStep3(),
                _ => _buildStep4(),
              },
            ),
          ),
        ),
      ),
    );
  }

  // ── Step 1: Personal Info ─────────────────────────────────────────────────

  Widget _buildStep1() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _StepHeader(title: 'Personal Info', step: '1 of 4', icon: Icons.person_outline),
      const SizedBox(height: 24),
      Row(children: [
        Expanded(child: AppField(label: 'First Name', hint: 'Ahmed', icon: Icons.person_outline, controller: _firstNameCtrl)),
        const SizedBox(width: 12),
        Expanded(child: AppField(label: 'Last Name',  hint: 'Hassan', icon: Icons.person_outline, controller: _lastNameCtrl)),
      ]),
      const SizedBox(height: 16),
      AppField(label: 'Email', hint: 'ahmed@email.com', icon: Icons.email_outlined,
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
      AppField(label: 'Phone', hint: '+1 234 567 8900', icon: Icons.phone_outlined,
        controller: _phoneCtrl, keyboardType: TextInputType.phone),
      const SizedBox(height: 16),
      // DOB picker
      GestureDetector(
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: _selectedDob ?? DateTime(1995, 1, 1),
            firstDate: DateTime(1920),
            lastDate: DateTime.now().subtract(const Duration(days: 365 * 16)),
          );
          if (picked != null) {
            setState(() {
              _selectedDob = picked;
              _dobCtrl.text = '${picked.day}/${picked.month}/${picked.year}';
            });
          }
        },
        child: AbsorbPointer(child: AppField(
          label: 'Date of Birth',
          hint: 'DD/MM/YYYY',
          icon: Icons.cake_outlined,
          controller: _dobCtrl,
        )),
      ),
      const SizedBox(height: 16),
      // Gender selector
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Gender', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
        const SizedBox(height: 10),
        Row(children: [
          for (final g in [('Male', 'MALE'), ('Female', 'FEMALE'), ('Other', 'PREFER_NOT_TO_SAY')])
            Expanded(child: Padding(
              padding: EdgeInsets.only(right: g.$2 == 'PREFER_NOT_TO_SAY' ? 0 : 8),
              child: GestureDetector(
                onTap: () => setState(() => _selectedGender = g.$2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _selectedGender == g.$2 ? AppColors.primarySoft : AppColors.surface,
                    border: Border.all(
                      color: _selectedGender == g.$2 ? AppColors.primary : AppColors.line,
                      width: _selectedGender == g.$2 ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(g.$1, textAlign: TextAlign.center,
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600,
                      color: _selectedGender == g.$2 ? AppColors.primary : AppColors.inkSecondary)),
                ),
              ),
            )),
        ]),
      ]),
      const SizedBox(height: 32),
      ElevatedButton(
        onPressed: () {
          if (_firstNameCtrl.text.trim().isEmpty || _emailCtrl.text.trim().isEmpty) {
            _showError('Please fill in name and email');
            return;
          }
          if (_phoneCtrl.text.trim().isEmpty) {
            _showError('Please enter your phone number');
            return;
          }
          _step.value = 1;
        },
        child: const Text('Continue'),
      ),
    ]);
  }

  // ── Step 2: Blood Type ────────────────────────────────────────────────────

  Widget _buildStep2() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _StepHeader(title: 'Blood Type', step: '2 of 4', icon: Icons.water_drop_outlined),
      const SizedBox(height: 24),
      Text('Select your blood type', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
      const SizedBox(height: 12),
      BloodTypeGrid(
        bloodTypes: _bloodTypes,
        selected: _selectedBlood,
        onSelected: (bt) => setState(() => _selectedBlood = bt),
      ),
      const SizedBox(height: 32),
      ElevatedButton(onPressed: () => _step.value = 2, child: const Text('Continue')),
      const SizedBox(height: 12),
      _BackButton(onPressed: () => _step.value = 0),
    ]);
  }

  // ── Step 3: Password ──────────────────────────────────────────────────────

  Widget _buildStep3() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _StepHeader(title: 'Set Password', step: '3 of 4', icon: Icons.lock_outline),
      const SizedBox(height: 24),
      AppField(
        label: 'Password', hint: 'Min 8 characters', icon: Icons.lock_outline,
        controller: _passCtrl, obscure: _obscurePass,
        trailing: IconButton(
          icon: Icon(_obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 17),
          color: AppColors.inkTertiary,
          onPressed: () => setState(() => _obscurePass = !_obscurePass),
        ),
      ),
      const SizedBox(height: 16),
      AppField(
        label: 'Confirm Password', hint: 'Repeat password', icon: Icons.lock_outline,
        controller: _confirmPassCtrl, obscure: _obscureConfirm,
        trailing: IconButton(
          icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 17),
          color: AppColors.inkTertiary,
          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
        ),
      ),
      const SizedBox(height: 12),
      _HintRow(icon: Icons.check_circle_outline, text: 'At least 8 characters', met: _passCtrl.text.length >= 8),
      _HintRow(icon: Icons.check_circle_outline, text: 'Uppercase letter (A-Z)', met: _passCtrl.text.contains(RegExp(r'[A-Z]'))),
      _HintRow(icon: Icons.check_circle_outline, text: 'Lowercase letter (a-z)', met: _passCtrl.text.contains(RegExp(r'[a-z]'))),
      _HintRow(icon: Icons.check_circle_outline, text: 'Number (0-9)', met: _passCtrl.text.contains(RegExp(r'[0-9]'))),
      _HintRow(icon: Icons.check_circle_outline, text: 'Special character (@#\$%...)', met: _passCtrl.text.contains(RegExp(r'[!@#\$%^&*()_+\-=\[\]{};:"\|,.<>/?]'))),
      _HintRow(icon: Icons.check_circle_outline, text: 'Passwords match',
        met: _passCtrl.text.isNotEmpty && _passCtrl.text == _confirmPassCtrl.text),
      const SizedBox(height: 32),
      ElevatedButton(
        onPressed: () {
          if (_passCtrl.text.length < 8) { _showError('Password must be at least 8 characters.'); return; }
          if (!_passCtrl.text.contains(RegExp(r'[A-Z]'))) { _showError('Password must include an uppercase letter.'); return; }
          if (!_passCtrl.text.contains(RegExp(r'[a-z]'))) { _showError('Password must include a lowercase letter.'); return; }
          if (!_passCtrl.text.contains(RegExp(r'[0-9]'))) { _showError('Password must include a number.'); return; }
          if (!_passCtrl.text.contains(RegExp(r'[!@#\$%^&*()_+\-=\[\]{};:"\|,.<>/?]'))) { _showError('Password must include a special character (e.g. @#\$%).'); return; }
          if (_passCtrl.text != _confirmPassCtrl.text) { _showError('Passwords do not match.'); return; }
          _step.value = 3;
        },
        child: const Text('Continue'),
      ),
      const SizedBox(height: 12),
      _BackButton(onPressed: () => _step.value = 1),
    ]);
  }

  // ── Step 4: Location ──────────────────────────────────────────────────────

  Widget _buildStep4() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _StepHeader(title: 'Your Location', step: '4 of 4', icon: Icons.location_on_outlined),
      const SizedBox(height: 8),
      Text(
        'Tap anywhere on the map to pin your location, or use GPS.',
        style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary),
      ),
      const SizedBox(height: 16),
      LocationMapPicker(
        selectedLocation: _selectedLocation,
        mapController: _mapController,
        loadingGps: _loadingGps,
        onTap: (point) => setState(() => _selectedLocation = point),
        onDetectGps: _detectGps,
      ),
      const SizedBox(height: 24),
      ElevatedButton(
        onPressed: _submitting ? null : _submit,
        child: _submitting
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Text('Create Account'),
      ),
      const SizedBox(height: 12),
      _BackButton(onPressed: () => _step.value = 2),
    ]);
  }
}

// ── Local private widgets ─────────────────────────────────────────────────────

class _StepHeader extends StatelessWidget {
  final String title;
  final String step;
  final IconData icon;

  const _StepHeader({required this.title, required this.step, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink, letterSpacing: -0.5)),
        Text('Step $step', style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary)),
      ])),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: AppColors.primary, size: 24),
      ),
    ]);
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _BackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onPressed,
      child: Text('Back', style: GoogleFonts.inter(color: AppColors.ink)),
    );
  }
}

class _HintRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool met;

  const _HintRow({required this.icon, required this.text, required this.met});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(children: [
        Icon(met ? Icons.check_circle_rounded : Icons.radio_button_unchecked, size: 15,
          color: met ? AppColors.success : AppColors.inkTertiary),
        const SizedBox(width: 8),
        Text(text, style: GoogleFonts.inter(fontSize: 12,
          color: met ? AppColors.success : AppColors.inkTertiary)),
      ]),
    );
  }
}
