import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../actions/domain/action_follow_up.dart';
import '../../../investigations/presentation/pages/analysis_methods_page.dart';
import '../../../investigations/presentation/pages/guided_analysis_page.dart';
import '../../../occurrences/domain/occurrence.dart';
import '../../domain/history_repository.dart';
import '../../domain/investigation_history_entry.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({this.repository, super.key});

  final HistoryRepository? repository;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<InvestigationHistoryEntry> _items = const [];
  OccurrenceStatus? _stage;
  ActionOutcome? _outcome;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = widget.repository;
    if (repository == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final items = await repository.listMine(
        stage: _stage,
        outcome: _outcome,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      currentRoute: AppRoutes.history,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'Histórico',
            subtitle:
                'Consulte suas investigações anteriores e reutilize aprendizados.',
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionCard(
            title: 'Filtros',
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 700) {
                  return Column(
                    children: [
                      _statusFilter(),
                      const SizedBox(height: AppSpacing.md),
                      _outcomeFilter(),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: _statusFilter()),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: _outcomeFilter()),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionCard(child: _body()),
        ],
      ),
    );
  }

  Widget _statusFilter() => DropdownButtonFormField<OccurrenceStatus?>(
        key: const Key('historyStatusFilter'),
        initialValue: _stage,
        decoration: const InputDecoration(labelText: 'Status'),
        items: [
          const DropdownMenuItem(value: null, child: Text('Todos os status')),
          for (final status in OccurrenceStatus.values)
            DropdownMenuItem(value: status, child: Text(status.label)),
        ],
        onChanged: (value) {
          setState(() => _stage = value);
          _load();
        },
      );

  Widget _outcomeFilter() => DropdownButtonFormField<ActionOutcome?>(
        key: const Key('historyOutcomeFilter'),
        initialValue: _outcome,
        decoration: const InputDecoration(labelText: 'Resultado'),
        items: [
          const DropdownMenuItem(value: null, child: Text('Todos os resultados')),
          for (final outcome in ActionOutcome.values)
            DropdownMenuItem(value: outcome, child: Text(outcome.label)),
        ],
        onChanged: (value) {
          setState(() => _outcome = value);
          _load();
        },
      );

  Widget _body() {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (_failed) {
      return Center(
        child: Column(
          children: [
            const Text('Não foi possível carregar o histórico.'),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: _load,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return const Text(
        'Nenhuma investigação encontrada para os filtros atuais.',
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _items.length,
      separatorBuilder: (_, __) => const Divider(height: 32),
      itemBuilder: (context, index) => _HistoryTile(
        entry: _items[index],
        onTap: widget.repository == null
            ? null
            : () => _open(_items[index]),
      ),
    );
  }

  void _open(InvestigationHistoryEntry entry) {
    if (!entry.isPartial) {
      Navigator.of(context).pushNamed(
        AppRoutes.historyDetail,
        arguments: entry.followUpId,
      );
      return;
    }
    if (entry.actionPlanId != null ||
        entry.stage == OccurrenceStatus.actionPlanned) {
      Navigator.of(context).pushNamed(
        AppRoutes.actions,
        arguments: entry.occurrenceId,
      );
      return;
    }
    if (entry.methodApplicationId != null && entry.analysisMethod != null) {
      Navigator.of(context).pushNamed(
        AppRoutes.guidedAnalysis,
        arguments: GuidedAnalysisArguments(
          occurrenceId: entry.occurrenceId,
          method: entry.analysisMethod!,
        ),
      );
      return;
    }
    if (entry.investigationId != null) {
      Navigator.of(context).pushNamed(
        AppRoutes.investigations,
        arguments: entry.occurrenceId,
      );
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.analysisMethods,
      arguments: AnalysisMethodsArguments(occurrenceId: entry.occurrenceId),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry, required this.onTap});

  final InvestigationHistoryEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: Key('history-entry-${entry.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(child: Icon(Icons.history_rounded)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.occurrenceTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(entry.isPartial ? entry.methodUsed : entry.probableCause),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      StatusBadge(
                        label: entry.stage.label,
                        tone: _stageTone(entry.stage),
                      ),
                      StatusBadge(
                        label: entry.outcome?.label ?? 'Sem classificação',
                        tone: _outcomeTone(entry.outcome),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(_formatDate(entry.occurredOn)),
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.chevron_right_rounded),
            ],
          ],
        ),
      ),
    );
  }
}

BadgeTone _stageTone(OccurrenceStatus status) => switch (status) {
      OccurrenceStatus.registered => BadgeTone.warning,
      OccurrenceStatus.investigating => BadgeTone.info,
      OccurrenceStatus.actionPlanned => BadgeTone.warning,
      OccurrenceStatus.completed => BadgeTone.success,
    };

BadgeTone _outcomeTone(ActionOutcome? outcome) => switch (outcome) {
      ActionOutcome.worked => BadgeTone.success,
      ActionOutcome.partiallyWorked => BadgeTone.warning,
      ActionOutcome.didNotWork => BadgeTone.danger,
      null => BadgeTone.info,
    };

String _formatDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/${value.year}';