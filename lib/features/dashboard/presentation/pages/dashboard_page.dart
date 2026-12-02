import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/stat_card.dart';
import '../../../auth/presentation/widgets/auth_scope.dart';
import '../../domain/dashboard_repository.dart';
import '../../domain/dashboard_summary.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({this.repository, super.key});

  final DashboardRepository? repository;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DashboardSummary? _summary;
  bool _loading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });

    try {
      final summary = widget.repository == null
          ? DashboardSummary.zero
          : await widget.repository!.loadMine();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user!;

    return AppShell(
      currentRoute: AppRoutes.dashboard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'Olá, ${user.name}',
            subtitle: 'Acompanhe a evolução das suas melhorias.',
            trailing: FilledButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.newOccurrence),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Registrar atraso'),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_hasError)
            _DashboardError(onRetry: _loadSummary)
          else
            _MetricsGrid(summary: _summary ?? DashboardSummary.zero),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 40,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('Não foi possível carregar o resumo.'),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1100
            ? 4
            : constraints.maxWidth >= 600
                ? 2
                : 1;
        final width =
            (constraints.maxWidth - ((columns - 1) * AppSpacing.md)) / columns;
        final cards = [
          StatCard(
            label: 'Ocorrências',
            value: '${summary.totalOccurrences}',
            icon: Icons.error_outline_rounded,
          ),
          StatCard(
            label: 'Ações pendentes',
            value: '${summary.pendingActions}',
            icon: Icons.pending_actions_rounded,
            color: AppColors.warning,
          ),
          StatCard(
            label: 'Ações concluídas',
            value: '${summary.completedActions}',
            icon: Icons.task_alt_rounded,
            color: AppColors.success,
          ),
          StatCard(
            label: 'Resultados registrados',
            value: '${summary.registeredResults}',
            icon: Icons.insights_rounded,
            color: AppColors.primary,
          ),
        ];

        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children:
              cards.map((card) => SizedBox(width: width, child: card)).toList(),
        );
      },
    );
  }
}
