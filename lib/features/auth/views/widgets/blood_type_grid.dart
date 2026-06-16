import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';

class BloodTypeGrid extends StatelessWidget {
  final List<String> bloodTypes;
  final String selected;
  final ValueChanged<String> onSelected;

  const BloodTypeGrid({
    super.key,
    required this.bloodTypes,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.4,
      ),
      itemCount: bloodTypes.length,
      itemBuilder: (_, i) {
        final isSelected = selected == bloodTypes[i];
        return GestureDetector(
          onTap: () => onSelected(bloodTypes[i]),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isSelected ? AppColors.primary : AppColors.line, width: 1.5),
            ),
            child: Center(
              child: Text(
                bloodTypes[i],
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? Colors.white : AppColors.ink,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
