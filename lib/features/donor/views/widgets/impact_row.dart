import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/metric_tile.dart';

class ImpactRow extends StatelessWidget {
  final int donationCount;
  final int livesSaved;
  final int requestCount;

  const ImpactRow({super.key, required this.donationCount, required this.livesSaved, required this.requestCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: MetricTile(value: '$donationCount', label: 'Donations', icon: Icons.water_drop_rounded, color: AppColors.primary)),
        const SizedBox(width: 10),
        Expanded(child: MetricTile(value: '$livesSaved', label: 'Lives saved', icon: Icons.favorite_rounded, color: AppColors.success)),
        const SizedBox(width: 10),
        Expanded(child: MetricTile(value: '$requestCount', label: 'Requests', icon: Icons.notifications_rounded, color: AppColors.warning)),
      ],
    );
  }
}
