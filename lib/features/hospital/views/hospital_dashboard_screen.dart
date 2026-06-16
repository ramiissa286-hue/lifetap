import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/services/api_client.dart';
import '../data/hospital_service.dart';
import 'blood_request_form_screen.dart';
import 'matched_donors_screen.dart';
import 'blood_bank_dashboard_screen.dart';
import 'hospital_profile_tab.dart';
import 'hospital_notifications_screen.dart';
import 'ai_predictor_screen.dart';
import '../../tracking/views/live_tracking_screen.dart';
import 'widgets/request_card.dart';

class HospitalDashboardScreen extends StatefulWidget {
  const HospitalDashboardScreen({super.key});
  @override
  State<HospitalDashboardScreen> createState() => _HospitalDashboardScreenState();
}

class _HospitalDashboardScreenState extends State<HospitalDashboardScreen> {
  int _tab = 0;
  List<dynamic> _requests = [];
  int _totalBloodUnits = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        HospitalService.getMyRequests(),
        HospitalService.getInventory().catchError((_) => <dynamic>[]),
      ]);
      final items = results[0];
      final inventory = results[1];
      final totalUnits = inventory.fold<int>(0, (s, i) => s + ((i['units_available'] as num?)?.toInt() ?? 0));
      if (mounted) setState(() {
        _requests = items;
        _totalBloodUnits = totalUnits;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(index: _tab, children: [
        _buildDashboard(),
        const BloodBankDashboardScreen(embedded: true),
        const HospitalNotificationsScreen(),
        const HospitalProfileTab(),
      ]),
      floatingActionButton: _tab == 0 ? FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const BloodRequestFormScreen()));
          _loadRequests();
        },
        backgroundColor: AppColors.primary,
        elevation: 0,
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
        label: Text('New Request', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
      ) : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16, offset: const Offset(0, -4))],
        ),
        child: SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(children: [
            _NavItem(index: 0, icon: Icons.dashboard_rounded, label: 'Overview',  selectedIndex: _tab, onChanged: (i) => setState(() => _tab = i)),
            _NavItem(index: 1, icon: Icons.science_rounded,   label: 'Blood Bank',selectedIndex: _tab, onChanged: (i) => setState(() => _tab = i)),
            _NavItem(index: 2, icon: Icons.notifications_outlined, label: 'Messages', selectedIndex: _tab, onChanged: (i) => setState(() => _tab = i)),
            _NavItem(index: 3, icon: Icons.person_outline,    label: 'Profile',   selectedIndex: _tab, onChanged: (i) => setState(() => _tab = i)),
          ]),
        )),
      ),
    );
  }

  String get _responseRate {
    final total = _requests.length;
    if (total == 0) return '—';
    final responded = _requests.where((r) => r['status'] != 'OPEN').length;
    return '${((responded / total) * 100).round()}%';
  }

  Widget _buildDashboard() {
    final active = _requests.where((r) => r['status'] == 'OPEN' || r['status'] == 'MATCHING').length;
    return SafeArea(
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: _buildHeader(active)),
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverList(delegate: SliverChildListDelegate([
            _QuickActions(
              onNewRequest: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const BloodRequestFormScreen()));
                _loadRequests();
              },
              onTrackDonors: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveTrackingScreen())),
              onBloodBank: () => setState(() => _tab = 1),
            ),
            const SizedBox(height: 28),
            SectionLabel(title: 'Active Requests', action: 'Refresh', onAction: _loadRequests),
            const SizedBox(height: 14),
            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
            else if (_requests.isEmpty)
              _EmptyState()
            else
              ..._requests.map((r) => RequestCard(
                request: r as Map<String, dynamic>,
                onTap: () {
                  final bloodType = '${r['blood_type']}${r['rh_factor']}';
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => MatchedDonorsScreen(
                      requestId: r['request_id'].toString(),
                      bloodType: bloodType,
                      unitsNeeded: r['units_needed'] ?? 1,
                      isEmergency: r['urgency'] == 'EMERGENCY',
                    ),
                  ));
                },
              )),
          ])),
        ),
      ]),
    );
  }

  Widget _buildHeader(int activeCount) {
    final name = AuthState.name.isNotEmpty ? AuthState.name : 'Hospital';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
      decoration: const BoxDecoration(color: AppColors.dark),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: GoogleFonts.inter(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
            const SizedBox(height: 2),
            Text('Hospital Dashboard', style: GoogleFonts.inter(color: Colors.white.withOpacity(0.4), fontSize: 13)),
          ])),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiPredictorScreen())),
            child: Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18)),
          ),
          GestureDetector(
            onTap: () => setState(() => _tab = 3),
            child: Container(padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.person_outline, color: Colors.white, size: 18)),
          ),
        ]),
        const SizedBox(height: 20),
        Row(children: [
          _HeaderKpi(value: '$activeCount', label: 'Active\nRequests', color: AppColors.warning),
          _HeaderDivider(),
          _HeaderKpi(value: '${_requests.length}', label: 'Total\nRequests', color: const Color(0xFF4ADE80)),
          _HeaderDivider(),
          _HeaderKpi(value: '$_totalBloodUnits', label: 'Blood\nUnits', color: AppColors.primary),
          _HeaderDivider(),
          _HeaderKpi(value: _responseRate, label: 'Response\nRate', color: const Color(0xFF60A5FA)),
        ]),
      ]),
    );
  }
}

class _NavItem extends StatelessWidget {
  final int index;
  final IconData icon;
  final String label;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _NavItem({required this.index, required this.icon, required this.label, required this.selectedIndex, required this.onChanged});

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
        Text(label, style: GoogleFonts.inter(fontSize: 10, fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
          color: sel ? AppColors.primary : AppColors.inkTertiary)),
      ]),
    ));
  }
}

class _HeaderKpi extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _HeaderKpi({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Column(children: [
      Text(value, style: GoogleFonts.inter(color: color, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
      const SizedBox(height: 4),
      Text(label, textAlign: TextAlign.center, style: GoogleFonts.inter(color: Colors.white.withOpacity(0.4), fontSize: 10)),
    ]));
  }
}

class _HeaderDivider extends StatelessWidget {
  const _HeaderDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 32, color: Colors.white.withOpacity(0.08));
  }
}

class _QuickActions extends StatelessWidget {
  final VoidCallback onNewRequest;
  final VoidCallback onTrackDonors;
  final VoidCallback onBloodBank;

  const _QuickActions({required this.onNewRequest, required this.onTrackDonors, required this.onBloodBank});

  @override
  Widget build(BuildContext context) {
    final actions = [
      ('New\nRequest', Icons.add_circle_outline_rounded, AppColors.primary, onNewRequest),
      ('Track\nDonors', Icons.location_on_rounded, AppColors.success, onTrackDonors),
      ('Blood\nBank', Icons.science_outlined, AppColors.warning, onBloodBank),
    ];
    return Row(children: actions.asMap().entries.map((entry) {
      final a = entry.value;
      final isLast = entry.key == actions.length - 1;
      return Expanded(child: Padding(
        padding: EdgeInsets.only(right: isLast ? 0 : 10.0),
        child: GestureDetector(
          onTap: a.$4,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppShadows.sm,
            ),
            child: Column(children: [
              Container(padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: a.$3.withOpacity(0.10), borderRadius: BorderRadius.circular(12)),
                child: Icon(a.$2, color: a.$3, size: 20)),
              const SizedBox(height: 10),
              Text(a.$1, textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink)),
            ]),
          ),
        ),
      ));
    }).toList());
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), boxShadow: AppShadows.sm),
      child: Center(child: Column(children: [
        const Icon(Icons.water_drop_outlined, size: 40, color: AppColors.inkTertiary),
        const SizedBox(height: 12),
        Text('No active requests', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.inkSecondary)),
        const SizedBox(height: 4),
        Text('Tap + to create a blood request', style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkTertiary)),
      ])),
    );
  }
}
