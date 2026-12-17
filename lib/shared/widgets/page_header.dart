import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';

class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    required this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final small = MediaQuery.sizeOf(context).width < 600;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ModalRoute.of(context)?.canPop ?? false)
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Voltar'),
          ),
        Semantics(
          header: true,
          child: Text(
            title,
            style: theme.headlineLarge?.copyWith(fontSize: small ? 34 : 48),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          subtitle,
          style: theme.bodyLarge?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
    if (trailing == null) return heading;
    if (small || MediaQuery.textScalerOf(context).scale(16) > 20) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [heading, const SizedBox(height: 20), trailing!],
      );
    }
    return Row(
      children: [
        Expanded(child: heading),
        const SizedBox(width: AppSpacing.lg),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: trailing!,
        ),
      ],
    );
  }
}
