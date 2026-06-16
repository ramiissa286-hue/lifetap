import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/metric_tile.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/services/api_client.dart';
import '../data/hospital_service.dart';
import '../../shared/views/settings_screen.dart';
import 'widgets/stock_card.dart';
import 'widgets/pending_donation_card.dart';

class BloodBankDashboardScreen extends StatefulWidget {
  final bool embedded;
  final bool standalone;
  const BloodBankDashboardScreen({super.key, this.embedded = false, this.standalone = false});

  @override
  State<BloodBankDashboardScreen> createState() => _BloodBankDashboardScreenState();
}

class _BloodBankDashboardScreenState extends State<BloodBankDashboardScreen> {
  List<dynamic> _inventory = [];
  List<dynamic> _pendingDonations = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        HospitalService.getInventory(),
        HospitalService.getPendingDonations().catchError((_) => <dynamic>[]),
      ]);
      if (mounted) setState(() {
        _inventory = results[0];
        _pendingDonations = results[1];
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = 'Cannot connect to server'; _loading = false; });
    }
  }

  int get _totalUnits => _inventory.fold<int>(0, (s, i) => s + ((i['units_available'] as num?)?.toInt() ?? 0));
  int get _criticalCount => _inventory.where((i) => ((i['units_available'] as num?)?.toInt() ?? 0) < 5).length;
  int get _lowCount => _inventory.where((i) {
    final u = (i['units_available'] as num?)?.toInt() ?? 0;
    return u >= 5 && u < 15;
  }).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: widget.embedded ? null : AppBar(
        title: const Text('Blood Bank'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
                const SizedBox(height: 12),
                Text(_error!, style: GoogleFonts.inter(color: AppColors.inkSecondary)),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _load, child: const Text('Retry')),
              ]))
            : RefreshIndicator(
                onRefresh: _load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.embedded) ...[
                        Row(children: [
                          Expanded(child: Text(
                            widget.standalone ? AuthState.name.isNotEmpty ? AuthState.name : 'Blood Bank' : 'Blood Bank',
                            style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink))),
                          IconButton(icon: const Icon(Icons.refresh, size: 20), onPressed: _load, color: AppColors.inkSecondary),
                          if (widget.standalone)
                            IconButton(
                              icon: const Icon(Icons.settings_outlined, size: 20),
                              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                              color: AppColors.inkSecondary,
                            ),
                        ]),
                        Text('Real-time inventory & donations', style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary)),
                        const SizedBox(height: 20),
                      ],
                      Row(children: [
                        Expanded(child: MetricTile(label: 'Total Units', value: '$_totalUnits', icon: Icons.inventory_2_outlined, color: AppColors.primary)),
                        const SizedBox(width: 12),
                        Expanded(child: MetricTile(label: 'Critical', value: '$_criticalCount', icon: Icons.warning_amber_rounded, color: AppColors.danger)),
                        const SizedBox(width: 12),
                        Expanded(child: MetricTile(label: 'Low Stock', value: '$_lowCount', icon: Icons.trending_down, color: AppColors.warning)),
                      ]),
                      const SizedBox(height: 24),
                      const SectionLabel(title: 'Blood Inventory'),
                      const SizedBox(height: 12),
                      if (_inventory.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
                          child: Center(child: Text('No inventory data', style: GoogleFonts.inter(color: AppColors.inkSecondary))),
                        )
                      else
                        ..._inventory.map((i) => StockCard(item: i as Map<String, dynamic>)),

                      if (_pendingDonations.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        const SectionLabel(title: 'Pending Confirmations'),
                        const SizedBox(height: 12),
                        ..._pendingDonations.map((d) => PendingDonationCard(
                          donation: d as Map<String, dynamic>,
                          onConfirmed: _load,
                        )),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
