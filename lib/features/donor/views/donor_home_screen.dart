import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/services/api_client.dart';
import '../data/donor_service.dart';
import 'donor_notifications_screen.dart';
import 'donor_profile_screen.dart';
import 'widgets/donor_header.dart';
import 'widgets/donor_nav_bar.dart';
import 'widgets/alert_banner.dart';
import 'widgets/impact_row.dart';
import 'widgets/notification_card.dart';

class DonorHomeScreen extends StatefulWidget {
  const DonorHomeScreen({super.key});
  @override
  State<DonorHomeScreen> createState() => _DonorHomeScreenState();
}

class _DonorHomeScreenState extends State<DonorHomeScreen> {
  int _tab = 0;
  List<dynamic> _recentNotifs = [];
  int _unreadCount = 0;
  int _donationCount = 0;
  int _livesSaved = 0;
  int _requestCount = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      // If blood type is missing from cached session, fetch fresh profile
      final cachedBt = AuthState.user?['blood_type'] as String? ?? '';
      if (cachedBt.isEmpty && AuthState.userId.isNotEmpty) {
        final profile = await DonorService.getUserProfile(AuthState.userId);
        if (AuthState.user != null) {
          AuthState.user!['blood_type'] = profile['blood_type'];
          AuthState.user!['rh_factor'] = profile['rh_factor'];
          await AuthState.persist();
        }
      }

      final results = await Future.wait([
        DonorService.getNotifications(),
        DonorService.getDonationHistory(),
        DonorService.getMyMatches(),
      ]);
      if (mounted) {
        final notifs = results[0];
        final donations = results[1];
        final matches = results[2];
        final completed = donations.where((d) => d['status'] == 'COMPLETED').toList();
        setState(() {
          _recentNotifs = notifs.take(2).toList();
          _unreadCount = notifs.where((n) => n['status'] == 'SENT').length;
          _donationCount = completed.length;
          _livesSaved = completed.length;
          _requestCount = matches.length;
        });
      }
    } catch (_) {}
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get _bloodTypeDisplay {
    return bloodTypeToDisplaySafe(
      AuthState.user?['blood_type'] as String?,
      AuthState.user?['rh_factor'] as String?,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(
        index: _tab,
        children: [
          _buildHome(),
          const DonorNotificationsScreen(embedded: true),
          const DonorProfileScreen(embedded: true),
        ],
      ),
      bottomNavigationBar: DonorNavBar(
        selectedIndex: _tab,
        onChanged: (i) => setState(() => _tab = i),
      ),
    );
  }

  Widget _buildHome() {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: DonorHeader(greeting: _greeting, bloodTypeDisplay: _bloodTypeDisplay),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                ImpactRow(donationCount: _donationCount, livesSaved: _livesSaved, requestCount: _requestCount),
                const SizedBox(height: 28),
                if (_unreadCount > 0) ...[
                  AlertBanner(
                    unreadCount: _unreadCount,
                    onRespond: () => setState(() => _tab = 1),
                  ),
                  const SizedBox(height: 28),
                ],
                SectionLabel(
                  title: 'Recent Notifications',
                  action: 'See all',
                  onAction: () => setState(() => _tab = 1),
                ),
                const SizedBox(height: 14),
                if (_recentNotifs.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.sm,
                    ),
                    child: Center(
                      child: Text(
                        'No notifications yet',
                        style: GoogleFonts.inter(color: AppColors.inkSecondary),
                      ),
                    ),
                  )
                else
                  ..._recentNotifs.map(
                    (n) => NotificationCard(
                      notification: n as Map<String, dynamic>,
                      onTap: () => setState(() => _tab = 1),
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
