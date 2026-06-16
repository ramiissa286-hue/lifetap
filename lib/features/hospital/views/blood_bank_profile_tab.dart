import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/services/api_client.dart';
import '../../shared/views/edit_profile_screen.dart';
import '../../shared/views/settings_screen.dart';

class BloodBankProfileTab extends StatefulWidget {
  const BloodBankProfileTab({super.key});

  @override
  State<BloodBankProfileTab> createState() => _BloodBankProfileTabState();
}

class _BloodBankProfileTabState extends State<BloodBankProfileTab> {
  Map<String, dynamic>? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await http.get(Uri.parse('$kBaseUrl/users/me'), headers: apiHeaders);
      final data = await parseResponse(res);
      if (mounted) setState(() {
        _profile = data['user'] as Map<String, dynamic>? ?? data;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _initials {
    final name = _profile?['name'] as String? ?? AuthState.name;
    if (name.isEmpty) return '?';
    return name.split(' ').map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();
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
                  const _SectionLabel('Blood Bank Info'),
                  const SizedBox(height: 12),
                  _infoCard(),
                  const SizedBox(height: 24),
                  const _SectionLabel('Actions'),
                  const SizedBox(height: 12),
                  _ActionTile(
                    icon: Icons.edit_outlined,
                    color: AppColors.primary,
                    label: 'Edit Profile',
                    onTap: () async {
                      if (_profile == null) return;
                      final updated = await Navigator.push<bool>(context,
                        MaterialPageRoute(builder: (_) => EditProfileScreen(profile: _profile!)));
                      if (updated == true) _load();
                    },
                  ),
                  const SizedBox(height: 8),
                  _ActionTile(
                    icon: Icons.settings_outlined,
                    color: AppColors.inkSecondary,
                    label: 'Settings',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  ),
                ])),
              ),
            ]),
    );
  }

  Widget _buildHeader() {
    final name = _profile?['name'] as String? ?? AuthState.name;
    final email = _profile?['email'] as String? ?? AuthState.email;

    return Container(
      decoration: const BoxDecoration(color: AppColors.dark),
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
      child: Column(children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            color: AppColors.warning,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [BoxShadow(color: AppColors.warning.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Center(child: Text(_initials,
            style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1))),
        ),
        const SizedBox(height: 14),
        Text(name, style: GoogleFonts.inter(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        const SizedBox(height: 4),
        Text(email, style: GoogleFonts.inter(color: Colors.white.withOpacity(0.45), fontSize: 13)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(color: AppColors.warning.withOpacity(0.18), borderRadius: BorderRadius.circular(20)),
          child: Text('Blood Bank', style: GoogleFonts.inter(color: AppColors.warning, fontSize: 13, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  Widget _infoCard() {
    final phone = _profile?['phone'] as String? ?? '—';
    final lat   = _profile?['gps_lat']?.toString() ?? '—';
    final lng   = _profile?['gps_lng']?.toString() ?? '—';

    return AppCard(child: Column(children: [
      _InfoRow(Icons.phone_outlined, 'Phone', phone),
      const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: AppColors.lineLight)),
      _InfoRow(Icons.location_on_outlined, 'Latitude', lat),
      const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: AppColors.lineLight)),
      _InfoRow(Icons.location_on_outlined, 'Longitude', lng),
    ]));
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700,
      color: AppColors.inkTertiary, letterSpacing: 0.8));
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, size: 16, color: AppColors.inkTertiary),
    const SizedBox(width: 10),
    Text(label, style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary)),
    const Spacer(),
    Text(value, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
  ]);
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.color, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), boxShadow: AppShadows.sm),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.10), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18)),
        const SizedBox(width: 14),
        Text(label, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink)),
        const Spacer(),
        const Icon(Icons.chevron_right_rounded, color: AppColors.inkTertiary, size: 20),
      ]),
    ),
  );
}
