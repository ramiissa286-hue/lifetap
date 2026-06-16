import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import 'blood_bank_dashboard_screen.dart';
import 'blood_bank_profile_tab.dart';

class BloodBankHomeScreen extends StatefulWidget {
  const BloodBankHomeScreen({super.key});

  @override
  State<BloodBankHomeScreen> createState() => _BloodBankHomeScreenState();
}

class _BloodBankHomeScreenState extends State<BloodBankHomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(index: _tab, children: const [
        BloodBankDashboardScreen(embedded: true, standalone: true),
        BloodBankProfileTab(),
      ]),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16, offset: const Offset(0, -4))],
        ),
        child: SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(children: [
            _NavItem(index: 0, icon: Icons.science_rounded,   label: 'Inventory', selectedIndex: _tab, onChanged: (i) => setState(() => _tab = i)),
            _NavItem(index: 1, icon: Icons.person_outline,    label: 'Profile',   selectedIndex: _tab, onChanged: (i) => setState(() => _tab = i)),
          ]),
        )),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final int index;
  final IconData icon;
  final String label;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _NavItem({required this.index, required this.icon, required this.label,
    required this.selectedIndex, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final sel = selectedIndex == index;
    return Expanded(child: GestureDetector(
      onTap: () => onChanged(index),
      behavior: HitTestBehavior.opaque,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
          decoration: BoxDecoration(
            color: sel ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(icon, size: 22, color: sel ? AppColors.primary : AppColors.inkTertiary),
        ),
        const SizedBox(height: 2),
        Text(label, style: GoogleFonts.inter(fontSize: 10,
          fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
          color: sel ? AppColors.primary : AppColors.inkTertiary)),
      ]),
    ));
  }
}
