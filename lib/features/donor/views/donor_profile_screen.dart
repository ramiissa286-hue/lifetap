import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/services/api_client.dart';
import '../data/donor_service.dart';
import 'widgets/donation_history_tile.dart';
import '../../shared/views/edit_profile_screen.dart';
import '../../shared/views/settings_screen.dart';

class DonorProfileScreen extends StatefulWidget {
  final bool embedded;
  const DonorProfileScreen({super.key, this.embedded = false});
  @override
  State<DonorProfileScreen> createState() => _DonorProfileScreenState();
}

class _DonorProfileScreenState extends State<DonorProfileScreen> {
  Map<String, dynamic>? _profile;
  List<dynamic> _donationHistory = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final userId = AuthState.userId;
      if (userId.isNotEmpty) {
        final profile = await DonorService.getUserProfile(userId);
        final donations = await DonorService.getDonationHistory();
        if (mounted) setState(() {
          _profile = profile;
          _donationHistory = donations;
          _loading = false;
        });
      } else {
        if (mounted) setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _initials {
    final name = _profile?['name'] as String? ?? AuthState.name;
    if (name.isEmpty) return '?';
    return name.split(' ').map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();
  }

  String get _bloodTypeDisplay {
    final bt = _profile?['blood_type'] as String?
        ?? _profile?['bloodType'] as String?
        ?? '';
    final rh = _profile?['rh_factor'] as String?
        ?? _profile?['rhFactor'] as String?
        ?? '';
    if (bt.isEmpty) return 'N/A';
    return '$bt$rh';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(slivers: [
              SliverToBoxAdapter(child: _buildHeader()),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(delegate: SliverChildListDelegate([
                  _statsRow(),
                  const SizedBox(height: 28),
                  const SectionLabel(title: 'Personal Info'),
                  const SizedBox(height: 12),
                  _infoCard(),
                  const SizedBox(height: 28),
                  SectionLabel(title: 'Donation History', action: 'Refresh', onAction: _load),
                  const SizedBox(height: 12),
                  if (_donationHistory.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), boxShadow: AppShadows.sm),
                      child: Center(child: Text('No donations recorded yet', style: GoogleFonts.inter(color: AppColors.inkSecondary))),
                    )
                  else
                    ..._donationHistory.map((d) => DonationHistoryTile(donation: d as Map<String, dynamic>)),
                ])),
              ),
            ]),
    );
  }

  Widget _buildHeader() {
    final name = _profile?['name'] as String? ?? AuthState.name;
    final email = _profile?['email'] as String? ?? AuthState.email;
    final bt = _bloodTypeDisplay;

    return Container(
      decoration: const BoxDecoration(color: AppColors.dark),
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
      child: Column(children: [
        Row(children: [
          if (!widget.embedded)
            IconButton(icon: const Icon(Icons.arrow_back_ios_new, size: 16, color: Colors.white), onPressed: () => Navigator.pop(context))
          else
            const SizedBox(width: 8),
          const Spacer(),
          GestureDetector(
            onTap: () async {
              if (_profile == null) return;
              final updated = await Navigator.push<bool>(context,
                MaterialPageRoute(builder: (_) => EditProfileScreen(profile: _profile!)));
              if (updated == true) _load();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
              child: Text('Edit Profile', style: GoogleFonts.inter(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.settings_outlined, color: Colors.white, size: 18),
            ),
          ),
        ]),
        const SizedBox(height: 20),
        Stack(alignment: Alignment.center, children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Center(child: Text(_initials, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1))),
          ),
          Positioned(bottom: 0, right: 0, child: Container(
            width: 24, height: 24,
            decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle, border: Border.all(color: AppColors.dark, width: 2)),
            child: const Icon(Icons.check, color: Colors.white, size: 12),
          )),
        ]),
        const SizedBox(height: 14),
        Text(name, style: GoogleFonts.inter(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        const SizedBox(height: 4),
        Text(email, style: GoogleFonts.inter(color: Colors.white.withOpacity(0.45), fontSize: 13)),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (bt != 'N/A') Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
            child: Text('$bt Donor', style: GoogleFonts.inter(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              const Icon(Icons.verified_rounded, size: 14, color: Color(0xFF4ADE80)),
              const SizedBox(width: 5),
              Text('Active', style: GoogleFonts.inter(color: const Color(0xFF4ADE80), fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
      ]),
    );
  }

  Widget _statsRow() {
    return Row(children: [
      Expanded(child: _statBox('${_donationHistory.length}', 'Donations', AppColors.primary)),
      const SizedBox(width: 10),
      Expanded(child: _statBox('${_donationHistory.length * 3}', 'Lives saved', AppColors.success)),
      const SizedBox(width: 10),
      Expanded(child: _statBox(_bloodTypeDisplay, 'Blood Type', AppColors.warning)),
    ]);
  }

  Widget _statBox(String v, String l, Color c) => AppCard(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Column(children: [
      Text(v, style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: c, letterSpacing: -0.5)),
      const SizedBox(height: 3),
      Text(l, style: GoogleFonts.inter(fontSize: 11, color: AppColors.inkSecondary)),
    ]),
  );

  Widget _infoCard() {
    final phone = _profile?['phone'] as String? ?? '—';
    final dob = _profile?['dob'] as String? ?? '—';
    final gender = _profile?['gender'] as String? ?? '—';

    return AppCard(child: Column(children: [
      _infoRow(Icons.phone_outlined, 'Phone', phone),
      const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: AppColors.lineLight)),
      _infoRow(Icons.cake_outlined, 'Date of Birth', dob),
      const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: AppColors.lineLight)),
      _infoRow(Icons.person_outline, 'Gender', gender),
      const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: AppColors.lineLight)),
      _infoRow(Icons.water_drop_outlined, 'Blood Type', _bloodTypeDisplay),
    ]));
  }

  Widget _infoRow(IconData icon, String label, String val) => Row(children: [
    Icon(icon, size: 16, color: AppColors.inkTertiary),
    const SizedBox(width: 10),
    Text(label, style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary)),
    const Spacer(),
    Text(val, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
  ]);
}
