import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.color = AppColors.infoSoft,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final theme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(narrow ? AppSpacing.md : AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: color,
              child: Icon(icon, color: AppColors.textPrimary, size: 18),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              value,
              style: theme.headlineLarge?.copyWith(fontSize: narrow ? 34 : 44),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              style: theme.bodyMedium?.copyWith(
                fontSize: narrow ? 13 : 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
