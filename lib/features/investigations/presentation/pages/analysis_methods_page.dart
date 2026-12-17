import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../ai_assistant/domain/ai_repository.dart';
import '../../../ai_assistant/presentation/ai_suggestions.dart';
import '../../domain/analysis_method.dart';
import '../../domain/analysis_method_catalog.dart';
import '../../domain/method_application_repository.dart';
import '../../domain/method_application.dart';
import '../../domain/method_catalog_repository.dart';
import 'guided_analysis_page.dart';

class AnalysisMethodsArguments {
  const AnalysisMethodsArguments({
    required this.occurrenceId,
    this.readOnly = false,
  });

  final String occurrenceId;
  final bool readOnly;
}

class AnalysisMethodsPage extends StatefulWidget {
  const AnalysisMethodsPage({
    required this.occurrenceId,
    this.readOnly = false,
    this.aiRepository,
    this.catalogRepository,
    this.applicationRepository,
    super.key,
  });

  final String occurrenceId;
  final bool readOnly;
  final AiRepository? aiRepository;
  final MethodCatalogRepository? catalogRepository;
  final MethodApplicationRepository? applicationRepository;

  @override
  State<AnalysisMethodsPage> createState() => _AnalysisMethodsPageState();
}

class _AnalysisMethodsPageState extends State<AnalysisMethodsPage> {
  static const _executableCodes = {
    'five_whys',
    'ishikawa',
    'pdca',
    'prioritization_matrix',
  };
  late Future<_AnalysisMethodsData> _data;
  ProblemSituationType _situation = ProblemSituationType.recurringProblem;

  bool get _isCatalogOverview =>
      widget.occurrenceId.isEmpty && !widget.readOnly;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_AnalysisMethodsData> _load() async {
    final methods = await widget.catalogRepository?.listAll() ??
        const <AnalysisMethodCatalogEntry>[];
    final applications = widget.occurrenceId.isEmpty
        ? const <MethodApplication>[]
        : await widget.applicationRepository
                ?.listForOccurrence(widget.occurrenceId) ??
            const <MethodApplication>[];
    return _AnalysisMethodsData(methods, applications);
  }

  @override
  Widget build(BuildContext context) => AppShell(
        currentRoute: AppRoutes.investigations,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: _isCatalogOverview
                  ? 'Métodos de investigação'
                  : widget.readOnly
                      ? 'Análises da ocorrência'
                      : 'Escolher método de análise',
              subtitle: _isCatalogOverview
                  ? 'Conheça as abordagens disponíveis e selecione uma ocorrência para iniciar uma análise.'
                  : widget.readOnly
                      ? 'Consulte os métodos já aplicados sem iniciar uma nova análise.'
                      : 'Use a recomendação como apoio e confirme a abordagem mais adequada.',
              trailing: _isCatalogOverview
                  ? FilledButton.icon(
                      key: const Key('chooseOccurrenceToAnalyze'),
                      onPressed: () => Navigator.of(context)
                          .pushReplacementNamed(AppRoutes.occurrences),
                      icon: const Icon(Icons.list_alt_outlined),
                      label: const Text('Escolher ocorrência'),
                    )
                  : null,
            ),
            const SizedBox(height: AppSpacing.xl),
            FutureBuilder<_AnalysisMethodsData>(
              future: _data,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Text('Não foi possível carregar os métodos.');
                }
                final data =
                    snapshot.data ?? const _AnalysisMethodsData([], []);
                final executableMethods = data.methods
                    .where((method) => _executableCodes.contains(method.code))
                    .toList(growable: false);
                final historicalCodes = data.applications
                    .map((application) => application.methodCode)
                    .toSet();
                final activeMethods = executableMethods
                    .where((method) => method.isActive)
                    .toList(growable: false);
                final existingMethods = executableMethods
                    .where((method) => historicalCodes.contains(method.code))
                    .toList(growable: false);
                final archivedMethods = existingMethods
                    .where((method) => !method.isActive)
                    .toList(growable: false);
                if (widget.catalogRepository == null ||
                    (!_isCatalogOverview &&
                        widget.applicationRepository == null)) {
                  return const Text(
                    'O catálogo de métodos não está configurado.',
                  );
                }
                if (widget.readOnly && existingMethods.isEmpty) {
                  return const Text(
                    'Nenhuma análise anterior foi registrada para esta ocorrência.',
                  );
                }
                if (!widget.readOnly &&
                    activeMethods.isEmpty &&
                    archivedMethods.isEmpty) {
                  return const Text(
                    'Nenhum método ativo está cadastrado no momento.',
                  );
                }
                final recommendations = widget.readOnly || _isCatalogOverview
                    ? const <AnalysisMethodCatalogEntry>[]
                    : const MethodRecommendationService().recommendFor(
                        _situation,
                        registeredMethods: activeMethods,
                      );
                final recommendedCodes =
                    recommendations.map((method) => method.code).toSet();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.readOnly) ...[
                      Text(
                        'Análises anteriores',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final method in existingMethods) ...[
                        _MethodCard(
                          method: method,
                          recommended: false,
                          archived: !method.isActive,
                          historicalOnly: true,
                          onOpen: () => _open(method),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ] else ...[
                      if (!_isCatalogOverview)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 490),
                          child: DropdownButtonFormField<ProblemSituationType>(
                            key: const Key('problemSituation'),
                            isExpanded: true,
                            initialValue: _situation,
                            decoration: const InputDecoration(
                              labelText: 'Qual situação você quer analisar?',
                            ),
                            items: [
                              for (final situation
                                  in ProblemSituationType.values)
                                DropdownMenuItem(
                                  value: situation,
                                  child: Text(situation.label),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _situation = value);
                              }
                            },
                          ),
                        ),
                      if (!_isCatalogOverview)
                        const SizedBox(height: AppSpacing.lg),
                      if (!_isCatalogOverview &&
                          activeMethods.isNotEmpty &&
                          widget.aiRepository != null) ...[
                        AiSuggestions(
                          key: ValueKey(_situation),
                          repository: widget.aiRepository!,
                          request: AiRequest.recommend(
                            widget.occurrenceId,
                            _situation.name,
                          ),
                          enabled: true,
                          methodTitles: {
                            for (final method in activeMethods)
                              method.code: method.title,
                          },
                          onOpenMethod: (code) => _open(
                            activeMethods.firstWhere((m) => m.code == code),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (!_isCatalogOverview && recommendations.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(bottom: AppSpacing.md),
                          child: Text(
                            'Não há uma recomendação padrão para esta situação. Consulte os métodos disponíveis abaixo.',
                          ),
                        ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          return Wrap(
                            spacing: 20,
                            runSpacing: 20,
                            children: [
                              for (final method in activeMethods)
                                SizedBox(
                                  width: width >= 900 ? (width - 20) / 2 : width,
                                  child: _MethodCard(
                                    method: method,
                                    recommended: recommendedCodes.contains(method.code),
                                    onOpen: _isCatalogOverview ? null : () => _open(method),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      if (archivedMethods.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Análises anteriores',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (final method in archivedMethods) ...[
                          _MethodCard(
                            method: method,
                            recommended: false,
                            archived: true,
                            historicalOnly: true,
                            onOpen: () => _open(method),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      );

  Future<void> _open(AnalysisMethodCatalogEntry method) async {
    if (widget.occurrenceId.isEmpty) {
      await Navigator.of(context).pushReplacementNamed(AppRoutes.occurrences);
      return;
    }
    if (method.code == AnalysisMethodType.fiveWhys.code) {
      await Navigator.of(context).pushNamed(
        AppRoutes.investigations,
        arguments: widget.occurrenceId,
      );
      return;
    }
    if (widget.applicationRepository == null) return;
    await Navigator.of(context).pushNamed(
      AppRoutes.guidedAnalysis,
      arguments: GuidedAnalysisArguments(
        occurrenceId: widget.occurrenceId,
        method: method,
        readOnly: widget.readOnly,
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.method,
    required this.recommended,
    required this.onOpen,
    this.archived = false,
    this.historicalOnly = false,
  });

  final AnalysisMethodCatalogEntry method;
  final bool recommended;
  final VoidCallback? onOpen;
  final bool archived;
  final bool historicalOnly;

  @override
  Widget build(BuildContext context) {
    final (icon, tint) = switch (method.code) {
      'five_whys' => (Icons.forum_outlined, AppColors.lime),
      'ishikawa' => (Icons.account_tree_outlined, AppColors.peach),
      'pdca' => (Icons.sync_rounded, AppColors.sky),
      _ => (Icons.format_list_numbered_rounded, AppColors.successSoft),
    };
    final text = Theme.of(context).textTheme;
    final body = text.bodyLarge?.copyWith(
      color: recommended ? AppColors.infoSoft : AppColors.textSecondary,
    );
    return SectionCard(
      color: recommended ? AppColors.primaryDark : AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              CircleAvatar(
                backgroundColor: tint,
                foregroundColor: AppColors.textPrimary,
                child: Icon(icon),
              ),
              if (recommended)
                const Chip(
                  backgroundColor: AppColors.lime,
                  label: Text('Recomendado'),
                ),
              if (archived) const Chip(label: Text('Arquivado')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            method.title,
            style: text.headlineLarge?.copyWith(
              fontSize: 28,
              color: recommended ? Colors.white : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(method.purpose, style: body),
          const SizedBox(height: AppSpacing.md),
          Text('Etapas: ${method.steps.join(' • ')}', style: body),
          const SizedBox(height: AppSpacing.sm),
          Text('Limitações: ${method.limitations}', style: body),
          if (onOpen != null) ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              key: Key('open-${method.code}'),
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: recommended ? AppColors.lime : AppColors.infoSoft,
                foregroundColor: AppColors.textPrimary,
              ),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(
                historicalOnly ? 'Abrir análise anterior' : 'Aplicar método',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnalysisMethodsData {
  const _AnalysisMethodsData(this.methods, this.applications);
  final List<AnalysisMethodCatalogEntry> methods;
  final List<MethodApplication> applications;
}
