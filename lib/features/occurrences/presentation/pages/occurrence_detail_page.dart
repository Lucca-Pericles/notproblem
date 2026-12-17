import 'package:flutter/material.dart';
import '../../../../app/app_routes.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/page_columns.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../investigations/domain/five_whys_investigation.dart';
import '../../../investigations/domain/five_whys_repository.dart';
import '../../../investigations/domain/method_application.dart';
import '../../../investigations/domain/method_application_repository.dart';
import '../../../investigations/presentation/pages/analysis_methods_page.dart';
import '../../domain/occurrence.dart';
import '../../domain/occurrence_repository.dart';

class OccurrenceDetailPage extends StatefulWidget {
  const OccurrenceDetailPage({
    required this.occurrenceId,
    this.repository,
    this.fiveWhysRepository,
    this.methodApplicationRepository,
    super.key,
  });
  final String occurrenceId;
  final OccurrenceRepository? repository;
  final FiveWhysRepository? fiveWhysRepository;
  final MethodApplicationRepository? methodApplicationRepository;
  @override
  State<OccurrenceDetailPage> createState() => _OccurrenceDetailPageState();
}

class _OccurrenceDetailPageState extends State<OccurrenceDetailPage> {
  late Future<Occurrence?> _future;
  late Future<FiveWhysInvestigation?> _fiveWhysFuture;
  late Future<List<MethodApplication>> _methodApplicationsFuture;
  @override
  void initState() {
    super.initState();
    _future = _load();
    _fiveWhysFuture = _loadFiveWhys();
    _methodApplicationsFuture = _loadMethodApplications();
  }

  Future<Occurrence?> _load() =>
      widget.occurrenceId.isEmpty || widget.repository == null
          ? Future.value(null)
          : widget.repository!.getById(widget.occurrenceId);
  Future<FiveWhysInvestigation?> _loadFiveWhys() =>
      widget.occurrenceId.isEmpty || widget.fiveWhysRepository == null
          ? Future.value(null)
          : widget.fiveWhysRepository!.findByOccurrence(widget.occurrenceId);
  Future<List<MethodApplication>> _loadMethodApplications() =>
      widget.occurrenceId.isEmpty || widget.methodApplicationRepository == null
          ? Future.value(const <MethodApplication>[])
          : widget.methodApplicationRepository!
              .listForOccurrence(widget.occurrenceId);
  @override
  Widget build(BuildContext context) => AppShell(
      currentRoute: AppRoutes.occurrences,
      child: FutureBuilder<Occurrence?>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError)
              return const Center(
                  child: Text('Não foi possível carregar a ocorrência.'));
            final item = snap.data;
            if (item == null)
              return const Center(child: Text('Ocorrência não encontrada.'));
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PageHeader(
                      title: item.title,
                      subtitle: '${item.project} · ${_date(item.occurredOn)}',
                      trailing: Align(
                        alignment: MediaQuery.sizeOf(context).width < 600
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: StatusBadge(label: item.status.label),
                      )),
                  const SizedBox(height: AppSpacing.xl),
                  PageColumns(
                    main: SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _field('Contexto', item.context),
                          const SizedBox(height: AppSpacing.lg),
                          _field('Impacto', item.impact),
                        ],
                      ),
                    ),
                    aside: SectionCard(
                      title: 'Próximo passo',
                      child: _buildActions(item),
                    ),
                  ),
                ]);
          }));
  Widget _buildActions(Occurrence item) =>
      FutureBuilder<FiveWhysInvestigation?>(
        future: _fiveWhysFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            );
          }
          if (snapshot.hasError) {
            return const Text(
              'Não foi possível verificar o estado da investigação.',
            );
          }
          return FutureBuilder<List<MethodApplication>>(
            future: _methodApplicationsFuture,
            builder: (context, methodSnapshot) {
              if (methodSnapshot.connectionState != ConnectionState.done) {
                return const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                );
              }
              final fiveWhysCompleted = snapshot.data?.isCompleted ?? false;
              final methodCompleted = methodSnapshot.data
                      ?.any((application) => application.isCompleted) ??
                  false;
              final analysisCompleted = fiveWhysCompleted || methodCompleted;
          final locked = item.status == OccurrenceStatus.actionPlanned ||
              item.status == OccurrenceStatus.completed;
          if (locked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'A análise foi concluída e o contexto não pode mais ser editado.',
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  key: const Key('openAnalysisMethods'),
                  onPressed: () => _openAnalysisMethods(item, readOnly: true),
                  icon: const Icon(Icons.auto_awesome_mosaic_outlined),
                  label: const Text('Ver métodos e análises'),
                ),
                if (analysisCompleted) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      if (fiveWhysCompleted)
                        OutlinedButton.icon(
                          key: const Key('openFiveWhys'),
                          onPressed: () => _openFiveWhys(item),
                          icon: const Icon(Icons.visibility_outlined),
                          label: const Text('Ver análise dos 5 Porquês'),
                        ),
                      FilledButton.icon(
                        key: const Key('openActionPlan'),
                        onPressed: () => _openActionPlan(item),
                        icon: const Icon(Icons.task_alt_rounded),
                        label: const Text('Causa e plano de ação'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                _deleteButton(item),
              ],
            );
          }
          return Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.icon(
                key: const Key('openAnalysisMethods'),
                onPressed: () => _openAnalysisMethods(item),
                icon: const Icon(Icons.auto_awesome_mosaic_outlined),
                label: const Text('Escolher método de análise'),
              ),
              if (snapshot.data != null)
                FilledButton.icon(
                  key: const Key('openFiveWhys'),
                  onPressed: () => _openFiveWhys(item),
                  icon: const Icon(Icons.account_tree_outlined),
                  label: Text(
                    fiveWhysCompleted
                        ? 'Ver análise dos 5 Porquês'
                        : 'Retomar análise dos 5 Porquês',
                  ),
                ),
              OutlinedButton(
                key: const Key('editContext'),
                onPressed: () => _edit(item),
                child: const Text('Editar contexto'),
              ),
              if (analysisCompleted)
                OutlinedButton.icon(
                  key: const Key('openActionPlan'),
                  onPressed: () => _openActionPlan(item),
                  icon: const Icon(Icons.task_alt_rounded),
                  label: const Text('Causa e plano de ação'),
                ),
              _deleteButton(item),
            ],
              );
            },
          );
        },
      );

  Widget _deleteButton(Occurrence item) => OutlinedButton.icon(
        key: const Key('deleteOccurrence'),
        onPressed: () => _delete(item),
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        icon: const Icon(Icons.delete_outline),
        label: const Text('Excluir ocorrência'),
      );

  Future<void> _delete(Occurrence item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir ocorrência?'),
        content: const Text(
          'Esta ação é permanente e também exclui as investigações, ações e '
          'aprendizados vinculados a esta ocorrência.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirmDeleteOccurrence'),
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await widget.repository!.delete(item.id);
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.occurrences,
        (route) => false,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível excluir a ocorrência.'),
          ),
        );
      }
    }
  }

  Future<void> _openFiveWhys(Occurrence item) async {
    await Navigator.of(context).pushNamed(
      AppRoutes.investigations,
      arguments: item.id,
    );
    if (mounted) {
      setState(() {
        _future = _load();
        _fiveWhysFuture = _loadFiveWhys();
        _methodApplicationsFuture = _loadMethodApplications();
      });
    }
  }

  Future<void> _openAnalysisMethods(
    Occurrence item, {
    bool readOnly = false,
  }) async {
    await Navigator.of(context).pushNamed(
      AppRoutes.analysisMethods,
      arguments: AnalysisMethodsArguments(
        occurrenceId: item.id,
        readOnly: readOnly,
      ),
    );
    if (mounted) {
      setState(() {
        _future = _load();
        _fiveWhysFuture = _loadFiveWhys();
        _methodApplicationsFuture = _loadMethodApplications();
      });
    }
  }

  Future<void> _openActionPlan(Occurrence item) async {
    await Navigator.of(context).pushNamed(
      AppRoutes.actions,
      arguments: item.id,
    );
    if (mounted) setState(() => _future = _load());
  }

  Widget _field(String l, String v) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpacing.xs),
        Text(v)
      ]);
  Future<void> _edit(Occurrence item) async {
    final controller = TextEditingController(text: item.context);
    final form = GlobalKey<FormState>();
    final value = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Editar contexto'),
                content: Form(
                    key: form,
                    child: TextFormField(
                        key: const Key('contextEditor'),
                        controller: controller,
                        maxLines: 5,
                        validator: (v) {
                          final n = v?.trim().length ?? 0;
                          return n < 2 || n > 4000
                              ? 'Use entre 2 e 4000 caracteres.'
                              : null;
                        })),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () {
                        if (form.currentState!.validate())
                          Navigator.pop(c, controller.text);
                      },
                      child: const Text('Salvar'))
                ]));
    controller.dispose();
    if (value == null) return;
    try {
      await widget.repository!.updateContext(item.id, value);
      if (mounted) setState(() => _future = _load());
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Não foi possível atualizar o contexto.')));
    }
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}
