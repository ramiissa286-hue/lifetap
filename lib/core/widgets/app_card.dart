import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// ── Elevated card container ──────────────────────────────────────────────────
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final Color? color;
  final BorderRadius? radius;

  const AppCard({super.key, required this.child, this.padding, this.onTap, this.color, this.radius});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color ?? AppColors.surface,
          borderRadius: radius ?? BorderRadius.circular(16),
          boxShadow: AppShadows.sm,
        ),
        child: child,
      ),
    );
  }
}
