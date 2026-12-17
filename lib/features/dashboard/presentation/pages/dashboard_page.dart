import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/brand.dart';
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
          _Welcome(name: user.name),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Seu ciclo de melhoria',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_hasError)
            _DashboardError(onRetry: _loadSummary)
          else
            _MetricsGrid(summary: _summary ?? DashboardSummary.zero),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Acesso rápido',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          const _Shortcuts(),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 740;
        final content = Padding(
          padding: EdgeInsets.all(narrow ? 24 : 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VISÃO GERAL',
                style: theme.labelMedium?.copyWith(
                  color: AppColors.lime,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Olá, $name',
                style: theme.headlineLarge?.copyWith(
                  color: Colors.white,
                  fontSize: narrow ? 38 : 58,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Acompanhe a evolução das suas melhorias.',
                style: theme.bodyLarge?.copyWith(color: AppColors.infoSoft),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.lime,
                  foregroundColor: AppColors.textPrimary,
                ),
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.newOccurrence);
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Registrar atraso'),
              ),
            ],
          ),
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.primaryDark,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.only(right: 14, bottom: 14),
            child: narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      content,
                      const SizedBox(height: 118, child: Landscape()),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: content),
                      const Expanded(
                        child: AspectRatio(
                          aspectRatio: 2.5,
                          child: Landscape(),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    const links = [
      (
        'Ocorrências',
        'Consulte os atrasos registrados.',
        Icons.file_copy_outlined,
        AppRoutes.occurrences,
      ),
      (
        'Investigações',
        'Conheça os métodos de análise.',
        Icons.search_rounded,
        AppRoutes.investigations,
      ),
      (
        'Aprendizados',
        'Relembre o que funcionou.',
        Icons.menu_book_rounded,
        AppRoutes.learningRecords,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final (label, hint, icon, route) in links)
              SizedBox(
                width: width < 940 ? width : (width - 2 * AppSpacing.md) / 3,
                child: Material(
                  color: AppColors.infoSoft,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(AppSpacing.md),
                    leading: Icon(icon, color: AppColors.primary),
                    title: Text(label),
                    subtitle: Text(hint),
                    trailing: const Icon(Icons.north_east_rounded),
                    onTap: () => Navigator.pushNamed(context, route),
                  ),
                ),
              ),
          ],
        );
      },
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
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final available = constraints.maxWidth / scale;
        final columns = available >= 1000
            ? 4
            : available >= 330
                ? 2
                : 1;
        final width =
            (constraints.maxWidth - ((columns - 1) * AppSpacing.md)) / columns;
        final cards = [
          StatCard(
            label: 'Ocorrências',
            value: '${summary.totalOccurrences}',
            icon: Icons.file_copy_outlined,
          ),
          StatCard(
            label: 'Ações pendentes',
            value: '${summary.pendingActions}',
            icon: Icons.pending_actions_rounded,
            color: AppColors.peach,
          ),
          StatCard(
            label: 'Ações concluídas',
            value: '${summary.completedActions}',
            icon: Icons.task_alt_rounded,
            color: AppColors.lime,
          ),
          StatCard(
            label: 'Resultados registrados',
            value: '${summary.registeredResults}',
            icon: Icons.insights_rounded,
            color: AppColors.sky,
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
