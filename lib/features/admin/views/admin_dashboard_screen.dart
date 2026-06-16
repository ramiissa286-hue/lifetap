import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/services/api_client.dart';
import '../data/admin_service.dart';
import '../../auth/views/login_screen.dart';
import 'widgets/verification_card.dart';
import 'widgets/admin_stats_tile.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  List<dynamic> _verifications = [];
  List<dynamic> _users = [];
  bool _loading = true;
  String _filterTab = 'Pending';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        AdminService.getAllVerifications(),
        AdminService.getAllUsers(),
      ]);
      if (mounted) {
        setState(() {
          _verifications = results[0];
          _users = results[1];
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  List<dynamic> get _filtered {
    if (_filterTab == 'Pending')
      return _verifications.where((v) => v['status'] == 'PENDING').toList();
    if (_filterTab == 'Approved')
      return _verifications.where((v) => v['status'] == 'APPROVED').toList();
    return _verifications.where((v) => v['status'] == 'REJECTED').toList();
  }

  Future<void> _review(String docId, String status) async {
    try {
      await AdminService.reviewVerification(docId, status);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Verification ${status.toLowerCase()} successfully',
              style: GoogleFonts.inter(),
            ),
            backgroundColor: status == 'APPROVED'
                ? AppColors.success
                : AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message, style: GoogleFonts.inter()),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  int get _pendingCount =>
      _verifications.where((v) => v['status'] == 'PENDING').length;
  int get _donorCount => _users.where((u) => u['role'] == 'DONOR').length;
  int get _hospitalCount => _users
      .where((u) => u['role'] == 'HOSPITAL' || u['role'] == 'BLOODBANK')
      .length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel(title: 'Platform Overview'),
                            const SizedBox(height: 12),
                            _platformOverview(),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                const Expanded(
                                  child: SectionLabel(
                                    title: 'Verification Queue',
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.refresh, size: 20),
                                  onPressed: _load,
                                  color: AppColors.inkSecondary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: ['Pending', 'Approved', 'Rejected'].map(
                                (tab) {
                                  final sel = tab == _filterTab;
                                  return GestureDetector(
                                    onTap: () =>
                                        setState(() => _filterTab = tab),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: sel
                                            ? AppColors.primary
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: sel
                                              ? AppColors.primary
                                              : AppColors.line,
                                        ),
                                      ),
                                      child: Text(
                                        tab,
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: sel
                                              ? Colors.white
                                              : AppColors.inkSecondary,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ).toList(),
                            ),
                            const SizedBox(height: 12),
                            ..._filtered.map(
                              (v) => VerificationCard(
                                verification: v as Map<String, dynamic>,
                                onReview: _review,
                              ),
                            ),
                            if (_filtered.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(32),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.line),
                                ),
                                child: Center(
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.check_circle_outline,
                                        size: 40,
                                        color: AppColors.success,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'All caught up!',
                                        style: GoogleFonts.inter(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      Text(
                                        'No $_filterTab verifications',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.admin_panel_settings,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin Dashboard',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'LifeTap Operations',
                      style: GoogleFonts.inter(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () async {
                  await AuthState.clear();
                  if (!mounted) return;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.logout,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: AdminStatsTile(
                  label: 'Total Donors',
                  value: '$_donorCount',
                  icon: Icons.people_outline,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AdminStatsTile(
                  label: 'Hospitals',
                  value: '$_hospitalCount',
                  icon: Icons.local_hospital_outlined,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AdminStatsTile(
                  label: 'Pending',
                  value: '$_pendingCount',
                  icon: Icons.pending_actions_outlined,
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _platformOverview() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          _overviewRow('Total Users', '${_users.length}', AppColors.primary),
          const Divider(height: 20, color: AppColors.line),
          _overviewRow(
            'Verified Institutions',
            '${_verifications.where((v) => v['status'] == 'APPROVED').length}',
            AppColors.success,
          ),
          const Divider(height: 20, color: AppColors.line),
          _overviewRow(
            'Pending Verifications',
            '$_pendingCount',
            AppColors.warning,
          ),
          const Divider(height: 20, color: AppColors.line),
          _overviewRow(
            'Rejected Documents',
            '${_verifications.where((v) => v['status'] == 'REJECTED').length}',
            AppColors.danger,
          ),
        ],
      ),
    );
  }

  Widget _overviewRow(String label, String value, Color color) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.inkSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}
