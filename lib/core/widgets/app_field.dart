import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

// ── Labelled text field ──────────────────────────────────────────────────────
class AppField extends StatelessWidget {
  final String label;
  final String? hint;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextEditingController? controller;
  final Widget? trailing;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;

  const AppField({
    super.key, required this.label, this.hint, this.icon,
    this.obscure = false, this.keyboardType, this.controller, this.trailing,
    this.focusNode, this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: GoogleFonts.inter(
        fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.inkSecondary,
      )),
      const SizedBox(height: 6),
      TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        focusNode: focusNode,
        onChanged: onChanged,
        style: GoogleFonts.inter(fontSize: 14, color: AppColors.ink, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: icon != null ? Icon(icon, size: 17) : null,
          suffixIcon: trailing,
        ),
      ),
    ]);
  }
}
