import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/blood_type_badge.dart';
import '../../../core/services/api_client.dart';
import '../data/hospital_service.dart';
import 'matched_donors_screen.dart';

class BloodRequestFormScreen extends StatefulWidget {
  const BloodRequestFormScreen({super.key});

  @override
  State<BloodRequestFormScreen> createState() => _BloodRequestFormScreenState();
}

class _BloodRequestFormScreenState extends State<BloodRequestFormScreen> {
  bool _isEmergency = false;
  String _selectedBlood = 'A+';
  int _units = 1;
  bool _submitting = false;

  final _bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final bt = bloodTypeFromDisplay(_selectedBlood);
      final rh = rhFactorFromDisplay(_selectedBlood);
      final request = await HospitalService.createRequest(
        bloodType: bt,
        rhFactor: rh,
        unitsNeeded: _units,
        urgency: _isEmergency ? 'EMERGENCY' : 'NORMAL',
      );
      if (!mounted) return;
      final requestId = request['request_id'].toString();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => MatchedDonorsScreen(
          requestId: requestId,
          bloodType: _selectedBlood,
          unitsNeeded: _units,
          isEmergency: _isEmergency,
        )),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.message, style: GoogleFonts.inter()),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Cannot connect to server', style: GoogleFonts.inter()),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Blood Request'),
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
            // Emergency toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                _UrgencyOption(isEmergency: false, label: 'Normal Request', icon: Icons.schedule, color: AppColors.success, selected: !_isEmergency, onTap: () => setState(() => _isEmergency = false)),
                _UrgencyOption(isEmergency: true, label: 'Emergency', icon: Icons.bolt, color: AppColors.danger, selected: _isEmergency, onTap: () => setState(() => _isEmergency = true)),
              ]),
            ),
            const SizedBox(height: 8),
            if (_isEmergency)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  const Icon(Icons.info_outline, color: AppColors.danger, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    'Emergency requests notify all nearby donors immediately',
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.danger),
                  )),
                ]),
              ),
            const SizedBox(height: 24),

            Text('Blood Type Required', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.4,
              ),
              itemCount: _bloodTypes.length,
              itemBuilder: (_, i) {
                final selected = _selectedBlood == _bloodTypes[i];
                return GestureDetector(
                  onTap: () => setState(() => _selectedBlood = _bloodTypes[i]),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: selected ? AppColors.primary : AppColors.line, width: 1.5),
                    ),
                    child: Center(child: Text(_bloodTypes[i], style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : AppColors.ink,
                    ))),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Units
            Text('Units Required', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(children: [
                _CounterBtn(icon: Icons.remove, onTap: () => setState(() { if (_units > 1) _units--; })),
                Expanded(child: Column(children: [
                  Text('$_units', style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  Text('units', style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
                ])),
                _CounterBtn(icon: Icons.add, onTap: () => setState(() => _units++)),
              ]),
            ),
            const SizedBox(height: 32),

            // Summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: (_isEmergency ? AppColors.danger : AppColors.primary).withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: (_isEmergency ? AppColors.danger : AppColors.primary).withOpacity(0.2)),
              ),
              child: Row(children: [
                BloodTypeBadge(type: _selectedBlood, size: 48),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Request Summary', style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary)),
                  const SizedBox(height: 2),
                  Text('$_units unit${_units > 1 ? 's' : ''} of $_selectedBlood • ${_isEmergency ? 'Emergency' : 'Normal'}',
                    style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ])),
              ]),
            ),
            const SizedBox(height: 24),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _isEmergency ? AppColors.danger : AppColors.primary,
              ),
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(_isEmergency ? Icons.bolt : Icons.send, size: 18),
                      const SizedBox(width: 8),
                      Text(_isEmergency ? 'Send Emergency Alert' : 'Post Request'),
                    ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _UrgencyOption extends StatelessWidget {
  final bool isEmergency;
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _UrgencyOption({
    required this.isEmergency, required this.label, required this.icon,
    required this.color, required this.selected, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: selected ? Colors.white : AppColors.inkSecondary),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.inter(
            fontSize: 13, fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.inkSecondary,
          )),
        ]),
      ),
    ));
  }
}

class _CounterBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CounterBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.line),
        ),
        child: Icon(icon, color: AppColors.ink, size: 20),
      ),
    );
  }
}
