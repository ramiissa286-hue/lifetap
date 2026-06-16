import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/services/api_client.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  const EditProfileScreen({super.key, required this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _medicalCtrl;
  String _selectedGender = 'PREFER_NOT_TO_SAY';
  DateTime? _selectedDob;
  bool _saving = false;

  final _genders = [('Male', 'MALE'), ('Female', 'FEMALE'), ('Other', 'PREFER_NOT_TO_SAY')];

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl    = TextEditingController(text: p['name'] as String? ?? '');
    _phoneCtrl   = TextEditingController(text: p['phone'] as String? ?? '');
    _medicalCtrl = TextEditingController(text: p['medical_condition'] as String? ?? '');
    final dob = p['dob'] as String?;
    _dobCtrl = TextEditingController(text: dob != null ? _formatDob(dob) : '');
    if (dob != null) {
      try { _selectedDob = DateTime.parse(dob.split('T').first); } catch (_) {}
    }
    _selectedGender = p['gender'] as String? ?? 'PREFER_NOT_TO_SAY';
  }

  String _formatDob(String iso) {
    try {
      final d = DateTime.parse(iso.split('T').first);
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) { return iso; }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _dobCtrl.dispose();
    _medicalCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final body = <String, dynamic>{};
      if (_nameCtrl.text.trim().isNotEmpty)  body['name']  = _nameCtrl.text.trim();
      if (_phoneCtrl.text.trim().isNotEmpty) body['phone'] = _phoneCtrl.text.trim();

      final role = widget.profile['role'] as String? ?? '';
      if (role == 'DONOR') {
        body['gender'] = _selectedGender;
        if (_selectedDob != null) {
          body['dob'] = '${_selectedDob!.year}-${_selectedDob!.month.toString().padLeft(2, '0')}-${_selectedDob!.day.toString().padLeft(2, '0')}';
        }
        body['medical_condition'] = _medicalCtrl.text.trim();
      }

      final res = await http.patch(
        Uri.parse('$kBaseUrl/users/me/profile'),
        headers: apiHeaders,
        body: jsonEncode(body),
      );
      await parseResponse(res);

      // Update cached user name
      if (body['name'] != null && AuthState.user != null) {
        AuthState.user!['name'] = body['name'];
        await AuthState.persist();
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Profile updated!', style: GoogleFonts.inter()),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Could not save changes. Check your connection.');
    } finally {
      if (mounted) setState(() => _saving = false);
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
    final role = widget.profile['role'] as String? ?? '';
    final isDonor = role == 'DONOR';

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text('Edit Profile', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _saving
                ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                : TextButton(
                    onPressed: _save,
                    child: Text('Save', style: GoogleFonts.inter(color: AppColors.primary, fontWeight: FontWeight.w700)),
                  ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppField(label: 'Full Name', hint: 'Your name', icon: Icons.person_outline, controller: _nameCtrl),
          const SizedBox(height: 16),
          AppField(label: 'Phone', hint: '+1 234 567 8900', icon: Icons.phone_outlined,
            controller: _phoneCtrl, keyboardType: TextInputType.phone),
          if (isDonor) ...[
            const SizedBox(height: 16),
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
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Gender', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
              const SizedBox(height: 10),
              Row(children: [
                for (final g in _genders)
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
            const SizedBox(height: 16),
            AppField(
              label: 'Medical Condition',
              hint: 'e.g. None, Hypertension…',
              icon: Icons.medical_information_outlined,
              controller: _medicalCtrl,
            ),
          ],
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Save Changes'),
          ),
        ],
      ),
    );
  }
}
