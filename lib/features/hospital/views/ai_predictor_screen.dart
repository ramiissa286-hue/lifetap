import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../../core/theme/app_theme.dart';
import '../../../core/services/api_client.dart';

class AiPredictorScreen extends StatefulWidget {
  const AiPredictorScreen({super.key});

  @override
  State<AiPredictorScreen> createState() => _AiPredictorScreenState();
}

class _AiPredictorScreenState extends State<AiPredictorScreen> {
  Map<String, dynamic>? _analysis;
  List<dynamic> _inventory = [];
  bool _loading = false;
  String? _error;
  String? _generatedAt;

  @override
  void initState() {
    super.initState();
    _runAnalysis();
  }

  Future<void> _runAnalysis() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await http.get(
        Uri.parse('$kBaseUrl/ai/predict'),
        headers: apiHeaders,
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) setState(() {
          _analysis = data['analysis'];
          _inventory = data['inventory'] ?? [];
          _generatedAt = data['generated_at'];
          _loading = false;
        });
      } else {
        final err = jsonDecode(res.body);
        throw Exception(err['message'] ?? 'Analysis failed');
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Color _riskColor(String risk) {
    switch (risk) {
      case 'CRITICAL': return AppColors.danger;
      case 'HIGH': return AppColors.warning;
      case 'MEDIUM': return const Color(0xFFF59E0B);
      default: return AppColors.success;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'CRITICAL': return AppColors.danger;
      case 'WARNING': return AppColors.warning;
      default: return AppColors.success;
    }
  }

  IconData _riskIcon(String risk) {
    switch (risk) {
      case 'CRITICAL': return Icons.emergency_rounded;
      case 'HIGH': return Icons.warning_amber_rounded;
      case 'MEDIUM': return Icons.info_outline_rounded;
      default: return Icons.check_circle_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
              color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 10),
          Text('AI Blood Predictor', style: GoogleFonts.inter(
            fontWeight: FontWeight.w700, fontSize: 18)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loading ? null : _runAnalysis,
          ),
        ],
      ),
      body: _loading
          ? _buildLoading()
          : _error != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildLoading() {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.auto_awesome_rounded,
          color: AppColors.primary, size: 40),
      ),
      const SizedBox(height: 20),
      Text('AI is analyzing your blood bank...', style: GoogleFonts.inter(
        fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
      const SizedBox(height: 8),
      Text('Checking inventory trends & demand patterns',
        style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary)),
      const SizedBox(height: 24),
      const CircularProgressIndicator(),
    ]));
  }

  Widget _buildError() {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.danger),
      const SizedBox(height: 12),
      Text('Analysis failed', style: GoogleFonts.inter(
        fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Text(_error ?? '', style: GoogleFonts.inter(
        fontSize: 13, color: AppColors.inkSecondary),
        textAlign: TextAlign.center),
      const SizedBox(height: 20),
      ElevatedButton(onPressed: _runAnalysis, child: const Text('Try Again')),
    ]));
  }

  Widget _buildContent() {
    if (_analysis == null) return const SizedBox();
    final status = _analysis!['overall_status'] as String? ?? 'STABLE';
    final summary = _analysis!['summary'] as String? ?? '';
    final nextAction = _analysis!['next_action'] as String? ?? '';
    final predictions = (_analysis!['predictions'] as List<dynamic>?) ?? [];
    final urgentTypes = (_analysis!['urgent_types'] as List<dynamic>?) ?? [];

    return RefreshIndicator(
      onRefresh: _runAnalysis,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          // Overall Status Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _statusColor(status),
                  _statusColor(status).withOpacity(0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(
                color: _statusColor(status).withOpacity(0.3),
                blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text('AI Analysis', style: GoogleFonts.inter(
                  color: Colors.white.withOpacity(0.85), fontSize: 13)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(status, style: GoogleFonts.inter(
                    color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ]),
              const SizedBox(height: 12),
              Text(summary, style: GoogleFonts.inter(
                color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500,
                height: 1.5)),
              if (urgentTypes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, children: urgentTypes.map((t) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('⚠️ $t', style: GoogleFonts.inter(
                    color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                )).toList()),
              ],
            ]),
          ),

          const SizedBox(height: 16),

          // Next Action
          if (nextAction.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primarySoft),
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.bolt_rounded,
                    color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recommended Action', style: GoogleFonts.inter(
                      fontSize: 11, color: AppColors.inkSecondary,
                      fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(nextAction, style: GoogleFonts.inter(
                      fontSize: 14, color: AppColors.ink,
                      fontWeight: FontWeight.w600)),
                  ])),
              ]),
            ),

          const SizedBox(height: 16),

          // Shortage Predictions
          if (predictions.isNotEmpty) ...[
            Text('Shortage Predictions', style: GoogleFonts.inter(
              fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
            const SizedBox(height: 10),
            ...predictions.map((p) {
              final risk = p['risk_level'] as String? ?? 'LOW';
              final riskColor = _riskColor(risk);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: riskColor.withOpacity(0.3)),
                  boxShadow: [BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: riskColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${p['blood_type']}${p['rh_factor'] ?? ''}',
                        style: GoogleFonts.inter(
                          fontSize: 18, fontWeight: FontWeight.w900,
                          color: riskColor)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(_riskIcon(risk), size: 14, color: riskColor),
                          const SizedBox(width: 4),
                          Text(risk, style: GoogleFonts.inter(
                            fontSize: 12, fontWeight: FontWeight.w800,
                            color: riskColor)),
                        ]),
                        Text('${p['units_available']} units available',
                          style: GoogleFonts.inter(
                            fontSize: 12, color: AppColors.inkSecondary)),
                      ],
                    )),
                    if (p['predicted_shortage_hours'] != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: riskColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${p['predicted_shortage_hours']}h',
                          style: GoogleFonts.inter(
                            fontSize: 13, fontWeight: FontWeight.w800,
                            color: riskColor)),
                      ),
                  ]),
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Text(p['reason'] ?? '', style: GoogleFonts.inter(
                    fontSize: 13, color: AppColors.inkSecondary)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(children: [
                      const Icon(Icons.lightbulb_outline_rounded,
                        size: 14, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Expanded(child: Text(p['recommendation'] ?? '',
                        style: GoogleFonts.inter(
                          fontSize: 12, color: AppColors.primary,
                          fontWeight: FontWeight.w600))),
                    ]),
                  ),
                ]),
              );
            }).toList(),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.success.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.check_circle_rounded,
                  color: AppColors.success, size: 28),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Text('All Blood Types Stable', style: GoogleFonts.inter(
                    fontSize: 15, fontWeight: FontWeight.w700,
                    color: AppColors.success)),
                  Text('No shortages predicted in the next 48 hours',
                    style: GoogleFonts.inter(
                      fontSize: 12, color: AppColors.success)),
                ])),
              ]),
            ),
          ],

          const SizedBox(height: 16),

          // Current Inventory
          Text('Current Inventory', style: GoogleFonts.inter(
            fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.9,
            ),
            itemCount: _inventory.length,
            itemBuilder: (_, i) {
              final item = _inventory[i];
              final units = item['units_available'] as int? ?? 0;
              Color unitColor;
              if (units == 0) unitColor = AppColors.danger;
              else if (units <= 3) unitColor = AppColors.warning;
              else unitColor = AppColors.success;

              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: unitColor.withOpacity(0.3)),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                  Text('${item['blood_type']}${item['rh_factor']}',
                    style: GoogleFonts.inter(
                      fontSize: 14, fontWeight: FontWeight.w900,
                      color: AppColors.ink)),
                  const SizedBox(height: 4),
                  Text('$units', style: GoogleFonts.inter(
                    fontSize: 20, fontWeight: FontWeight.w900,
                    color: unitColor)),
                  Text('units', style: GoogleFonts.inter(
                    fontSize: 9, color: AppColors.inkSecondary)),
                ]),
              );
            },
          ),

          const SizedBox(height: 16),

          // Generated at
          if (_generatedAt != null)
            Center(child: Text(
              'Generated at ${DateTime.parse(_generatedAt!).toLocal().toString().substring(0, 16)}',
              style: GoogleFonts.inter(fontSize: 11, color: AppColors.inkTertiary),
            )),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
