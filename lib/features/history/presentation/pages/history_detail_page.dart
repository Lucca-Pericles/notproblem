import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/time/app_date.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/page_columns.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../actions/domain/action_follow_up.dart';
import '../../domain/history_repository.dart';
import '../../domain/investigation_history_entry.dart';

class HistoryDetailPage extends StatefulWidget {
  const HistoryDetailPage({
    required this.followUpId,
    this.repository,
    super.key,
  });

  final String followUpId;
  final HistoryRepository? repository;

  @override
  State<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<HistoryDetailPage> {
  InvestigationHistoryEntry? _entry;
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
      final entry = await repository.findById(widget.followUpId);
      if (!mounted) return;
      setState(() {
        _entry = entry;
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Ciclo completo da investigação',
            subtitle: _entry?.occurrenceTitle ?? '',
          ),
          const SizedBox(height: AppSpacing.lg),
          _body(),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_failed) {
      return Center(
        child: Column(
          children: [
            const Text('Não foi possível carregar a investigação.'),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(onPressed: _load, child: const Text('Tentar novamente')),
          ],
        ),
      );
    }
    final entry = _entry;
    if (entry == null) {
      return const Center(child: Text('Investigação não encontrada.'));
    }
    return PageColumns(
      main: Column(
        children: [
          _occurrence(entry),
          const SizedBox(height: AppSpacing.lg),
          _investigation(entry),
          const SizedBox(height: AppSpacing.lg),
          _plan(entry),
        ],
      ),
      aside: Column(
        children: [
          _evaluation(entry),
          const SizedBox(height: AppSpacing.lg),
          _learning(entry),
        ],
      ),
    );
  }

  Widget _occurrence(InvestigationHistoryEntry entry) => SectionCard(
        title: 'Ocorrência',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _field('Projeto', entry.project),
            _field('Data', _formatDate(entry.occurredOn)),
            _field('Contexto', entry.context),
            _field('Impacto', entry.impact),
          ],
        ),
      );

  Widget _investigation(InvestigationHistoryEntry entry) => SectionCard(
        title: 'Investigação — ${entry.methodUsed}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (entry.analysisSummary != null)
              _field('Resumo final', entry.analysisSummary!)
            else
              for (var index = 0; index < entry.fiveWhys.length; index++)
                if (entry.fiveWhys[index].isNotEmpty)
                  _field('${index + 1}º porquê', entry.fiveWhys[index]),
          ],
        ),
      );

  Widget _plan(InvestigationHistoryEntry entry) => SectionCard(
        title: 'Causa e plano de ação',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _field('Causa provável', entry.probableCause),
            _field('Ação', entry.action),
            _field('Responsável', entry.responsible),
            _field('Prazo', _formatDate(entry.dueDate)),
            _field('Resultado esperado', entry.expectedResult),
            _field('Indicador', entry.indicator),
          ],
        ),
      );

  Widget _evaluation(InvestigationHistoryEntry entry) => SectionCard(
        title: 'Avaliação da ação',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                StatusBadge(
                  label: entry.status.label,
                  tone: _statusTone(entry.status),
                ),
                StatusBadge(
                  label: entry.outcome?.label ?? 'Sem classificação',
                  tone: _outcomeTone(entry.outcome),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _field(
              entry.status == ActionFollowUpStatus.completed
                  ? 'Data da avaliação'
                  : 'Última atualização',
              _formatDateTime(entry.evaluatedAt),
            ),
            _field(
              'Resultado observado',
              entry.observedResult ?? 'Ainda não informado.',
            ),
            const Divider(height: AppSpacing.xl),
            Text(
              'Observações',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (entry.notes.isEmpty)
              const Text('Nenhuma observação registrada.')
            else
              for (final note in entry.notes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notes_rounded),
                  title: Text(note.note),
                  subtitle: Text(_formatDateTime(note.createdAt)),
                ),
          ],
        ),
      );

  Widget _learning(InvestigationHistoryEntry entry) => SectionCard(
        title: 'Aprendizado registrado',
        child: entry.lessonLearned == null
            ? const Text('Nenhum aprendizado registrado até o momento.')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.lessonLearned!),
                  if (entry.learningRecordedAt != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Registrado em ${_formatDateTime(entry.learningRecordedAt!)}',
                    ),
                  ],
                ],
              ),
      );

  Widget _field(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.xs),
            Text(value),
          ],
        ),
      );
}

BadgeTone _statusTone(ActionFollowUpStatus status) => switch (status) {
      ActionFollowUpStatus.notStarted => BadgeTone.warning,
      ActionFollowUpStatus.inProgress => BadgeTone.info,
      ActionFollowUpStatus.completed => BadgeTone.success,
      ActionFollowUpStatus.cancelled => BadgeTone.danger,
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

String _formatDateTime(DateTime value) {
  final local = toSaoPauloTime(value);
  return '${_formatDate(local)} às '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}
