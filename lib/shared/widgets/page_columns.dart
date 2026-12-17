import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';

/// Mantém o formulário antes do contexto na leitura em telas estreitas.
class PageColumns extends StatelessWidget {
  const PageColumns({
    required this.main,
    required this.aside,
    super.key,
  });

  final Widget main;
  final Widget aside;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 960 ||
            MediaQuery.textScalerOf(context).scale(16) > 20) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [main, const SizedBox(height: AppSpacing.md), aside],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 13, child: main),
            const SizedBox(width: 28),
            Expanded(flex: 7, child: aside),
          ],
        );
      },
    );
  }
}
