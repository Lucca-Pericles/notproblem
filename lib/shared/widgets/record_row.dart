import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';

/// Colunas comuns das listas de ocorrências e investigações.
class RecordRow extends StatelessWidget {
  const RecordRow({
    required this.title,
    required this.contextLabel,
    required this.date,
    required this.status,
    this.result,
    this.description,
    this.onTap,
    super.key,
  });

  final String title;
  final String contextLabel;
  final String date;
  final Widget status;
  final Widget? result;
  final String? description;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final task = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        if (description != null) Text(description!, style: text.bodyMedium),
      ],
    );
    final detail = Text(contextLabel, style: text.bodyMedium);
    final dateLabel = Text(date, style: text.bodyMedium);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 880 &&
                      MediaQuery.textScalerOf(context).scale(14) <= 16) {
                    return _Columns(
                      task: task,
                      detail: detail,
                      date: dateLabel,
                      status: status,
                      result: result,
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      task,
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(spacing: 12, children: [detail, dateLabel]),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [status, if (result != null) result!],
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}

class RecordHeader extends StatelessWidget {
  const RecordHeader({this.history = false, super.key});

  final bool history;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 912 ||
            MediaQuery.textScalerOf(context).scale(14) > 16) {
          return const SizedBox.shrink();
        }
        return DefaultTextStyle(
          style: const TextStyle(
            fontFamily: 'DM Sans',
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 32, bottom: 16),
                child: _Columns(
                  task: const Text('TAREFA'),
                  detail: Text(history ? 'MÉTODO' : 'SPRINT OU PROJETO'),
                  date: const Text('DATA'),
                  status: const Text('STATUS'),
                  result: history ? const Text('RESULTADO') : null,
                ),
              ),
              const Divider(height: 1),
            ],
          ),
        );
      },
    );
  }
}

class _Columns extends StatelessWidget {
  const _Columns({
    required this.task,
    required this.detail,
    required this.date,
    required this.status,
    required this.result,
  });

  final Widget task;
  final Widget detail;
  final Widget date;
  final Widget status;
  final Widget? result;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(flex: 5, child: task),
        const SizedBox(width: 16),
        Expanded(flex: 4, child: detail),
        const SizedBox(width: 16),
        Expanded(flex: 3, child: date),
        Expanded(
          flex: 4,
          child: Align(alignment: Alignment.centerLeft, child: status),
        ),
        if (result != null)
          Expanded(
            flex: 5,
            child: Align(alignment: Alignment.centerLeft, child: result),
          ),
      ],
    );
  }
}
