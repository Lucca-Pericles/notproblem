import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/page_columns.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../actions/presentation/action_route_arguments.dart';
import '../../../ai_assistant/domain/ai_repository.dart';
import '../../../ai_assistant/presentation/ai_suggestions.dart';
import '../../domain/analysis_method_catalog.dart';
import '../../domain/ishikawa_analysis.dart';
import '../../domain/method_application.dart';
import '../../domain/method_application_repository.dart';
import '../../domain/pdca_analysis.dart';
import '../../domain/prioritization_matrix.dart';

class GuidedAnalysisArguments {
  const GuidedAnalysisArguments({
    required this.occurrenceId,
    required this.method,
    this.readOnly = false,
  });

  final String occurrenceId;
  final AnalysisMethodCatalogEntry method;
  final bool readOnly;
}

class GuidedAnalysisPage extends StatefulWidget {
  const GuidedAnalysisPage({
    required this.arguments,
    this.aiRepository,
    this.repository,
    super.key,
  });

  final GuidedAnalysisArguments arguments;
  final AiRepository? aiRepository;
  final MethodApplicationRepository? repository;

  @override
  State<GuidedAnalysisPage> createState() => _GuidedAnalysisPageState();
}

class _GuidedAnalysisPageState extends State<GuidedAnalysisPage> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{};
  MethodApplication? _application;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final repository = widget.repository;
    if (repository == null) {
      setState(() => _error = 'Repositório de análises indisponível.');
      return;
    }
    try {
      final application = await repository.getOrCreate(
        occurrenceId: widget.arguments.occurrenceId,
        methodCode: widget.arguments.method.code,
      );
      _restore(application.answers);
      if (mounted) setState(() => _application = application);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Não foi possível abrir esta análise.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => AppShell(
        currentRoute: AppRoutes.investigations,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: widget.arguments.method.title,
              subtitle: widget.arguments.method.purpose,
            ),
            const SizedBox(height: AppSpacing.lg),
            PageColumns(
              main: _analysisBody(),
              aside: SectionCard(
                title: 'Sobre o método',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Limitações', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(widget.arguments.method.limitations),
                    const SizedBox(height: AppSpacing.md),
                    Text('Etapas: ${widget.arguments.method.steps.join(' • ')}'),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  Widget _analysisBody() {
    if (_error != null) {
      return Text(
        _error!,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }
    final application = _application;
    if (application == null) return const Center(child: CircularProgressIndicator());
    if (application.isCompleted) {
      return _CompletedSummary(
        summary: application.finalSummary!,
        occurrenceId: widget.arguments.occurrenceId,
        applicationId: application.id,
      );
    }
    final assistant = _assistant(application);
    return SectionCard(
      title: switch (widget.arguments.method.code) {
        'ishikawa' => 'Causas por categoria',
        'pdca' => 'Etapas do ciclo',
        _ => 'Critérios e alternativas',
      },
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (assistant != null) ...[
              assistant,
              const SizedBox(height: AppSpacing.md),
            ],
            _buildFields(),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                OutlinedButton.icon(
                  key: const Key('saveDraft'),
                  onPressed: _saving ? null : _saveDraft,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Salvar rascunho'),
                ),
                FilledButton.icon(
                  key: const Key('completeAnalysis'),
                  onPressed: _saving ? null : _complete,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Validar e concluir'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget? _assistant(MethodApplication application) {
    final repository = widget.aiRepository;
    final args = widget.arguments;
    if (repository == null || args.readOnly || !args.method.isActive) {
      return null;
    }
    final request = switch (args.method.code) {
      'ishikawa' => AiRequest.ishikawa(args.occurrenceId, application.id),
      'pdca' => AiRequest.pdca(args.occurrenceId, application.id),
      _ => null,
    };
    if (request == null) return null;
    return AiSuggestions(
      key: ObjectKey(application),
      repository: repository,
      request: request,
      enabled: !_saving,
      fields: {
        for (final field in request.task.fields.keys) field: _controller(field),
      },
    );
  }

  Widget _buildFields() => switch (widget.arguments.method.code) {
        'ishikawa' => _IshikawaFields(controller: _controller),
        'pdca' => _PdcaFields(controller: _controller),
        'prioritization_matrix' => _MatrixFields(controller: _controller),
        _ => const Text('Este método não possui fluxo guiado cadastrado.'),
      };

  TextEditingController _controller(String name) =>
      _controllers.putIfAbsent(name, TextEditingController.new);

  void _restore(Map<String, dynamic> answers) {
    switch (widget.arguments.method.code) {
      case 'ishikawa':
        final model = IshikawaAnalysis.fromJson(answers);
        _controller('problem').text = model.problem;
        for (final category in IshikawaCategory.values) {
          _controller(category.value).text =
              model.causes[category]!.join(', ');
        }
        _controller('prioritizedCause').text = model.prioritizedCause;
        return;
      case 'pdca':
        final model = PdcaAnalysis.fromJson(answers);
        _controller('plan').text = model.plan;
        _controller('do').text = model.doStep;
        _controller('check').text = model.check;
        _controller('act').text = model.act;
        return;
      case 'prioritization_matrix':
        if (answers['criteriaText'] is String ||
            answers['alternativesText'] is String) {
          _controller('criteria').text =
              answers['criteriaText'] as String? ?? '';
          _controller('alternatives').text =
              answers['alternativesText'] as String? ?? '';
          return;
        }
        final model = PrioritizationMatrix.fromJson(answers);
        _controller('criteria').text = model.criteria
            .map((item) => '${item.name}|${item.weight}')
            .join('\n');
        _controller('alternatives').text = model.alternatives.map((item) {
          final values = model.criteria
              .map((criterion) => item.scores[criterion.name] ?? '')
              .join('|');
          return '${item.name}|$values';
        }).join('\n');
        return;
      default:
        return;
    }
  }

  ({Map<String, dynamic> answers, String summary}) _readAndValidate() {
    switch (widget.arguments.method.code) {
      case 'ishikawa':
        final causes = {
          for (final category in IshikawaCategory.values)
            category: _splitComma(_controller(category.value).text),
        };
        final model = IshikawaAnalysis(
          problem: _controller('problem').text,
          causes: causes,
          prioritizedCause: _controller('prioritizedCause').text,
        );
        if (!model.isValid) throw FormatException(model.validationErrors.join('\n'));
        return (answers: model.toJson(), summary: model.finalSummary);
      case 'pdca':
        final model = PdcaAnalysis(
          plan: _controller('plan').text,
          doStep: _controller('do').text,
          check: _controller('check').text,
          act: _controller('act').text,
        );
        if (!model.isValid) throw FormatException(model.validationErrors.join('\n'));
        return (answers: model.toJson(), summary: model.finalSummary);
      case 'prioritization_matrix':
        final model = _parseMatrix(
          _controller('criteria').text,
          _controller('alternatives').text,
        );
        if (!model.isValid) throw FormatException(model.validationErrors.join('\n'));
        return (answers: model.toJson(), summary: model.finalSummary);
      default:
        throw const FormatException('Método sem fluxo guiado.');
    }
  }

  Map<String, dynamic> _readDraft() {
    try {
      return _readAndValidate().answers;
    } on FormatException {
      return switch (widget.arguments.method.code) {
        'ishikawa' => {
            'problem': _controller('problem').text,
            'causes': {
              for (final category in IshikawaCategory.values)
                category.value: _splitComma(_controller(category.value).text),
            },
            'prioritizedCause': _controller('prioritizedCause').text,
          },
        'pdca' => {
            'plan': _controller('plan').text,
            'do': _controller('do').text,
            'check': _controller('check').text,
            'act': _controller('act').text,
          },
        _ => <String, dynamic>{
            'criteriaText': _controller('criteria').text,
            'alternativesText': _controller('alternatives').text,
          },
      };
    }
  }

  Future<void> _saveDraft() async {
    setState(() => _saving = true);
    try {
      final updated = await widget.repository!.saveDraft(
        applicationId: _application!.id,
        answers: _readDraft(),
      );
      if (mounted) {
        setState(() => _application = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rascunho salvo.')),
        );
      }
    } catch (_) {
      _showError('Não foi possível salvar o rascunho.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _complete() async {
    try {
      final result = _readAndValidate();
      setState(() => _saving = true);
      final updated = await widget.repository!.complete(
        applicationId: _application!.id,
        answers: result.answers,
        finalSummary: {'text': result.summary},
      );
      if (mounted) setState(() => _application = updated);
    } on FormatException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Não foi possível concluir a análise.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _IshikawaFields extends StatelessWidget {
  const _IshikawaFields({required this.controller});
  final TextEditingController Function(String) controller;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          _field(controller('problem'), 'Problema analisado'),
          for (final category in IshikawaCategory.values)
            _field(
              controller(category.value),
              '${category.label} — causas separadas por vírgula',
            ),
          _field(
            controller('prioritizedCause'),
            'Causa priorizada (copie uma causa registrada)',
          ),
        ],
      );
}

class _PdcaFields extends StatelessWidget {
  const _PdcaFields({required this.controller});
  final TextEditingController Function(String) controller;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          _field(controller('plan'), 'Plan — o que será feito?'),
          _field(controller('do'), 'Do — como foi executado?'),
          _field(controller('check'), 'Check — qual foi o resultado?'),
          _field(controller('act'), 'Act — o que padronizar ou ajustar?'),
        ],
      );
}

class _MatrixFields extends StatelessWidget {
  const _MatrixFields({required this.controller});
  final TextEditingController Function(String) controller;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Informe um item por linha usando o formato indicado.'),
          const SizedBox(height: AppSpacing.sm),
          _field(
            controller('criteria'),
            'Critérios: nome|peso (ex.: Impacto|2)',
            maxLines: 5,
          ),
          _field(
            controller('alternatives'),
            'Alternativas: nome|nota1|nota2 (ex.: Opção A|8|5)',
            maxLines: 7,
          ),
        ],
      );
}

class _CompletedSummary extends StatelessWidget {
  const _CompletedSummary({
    required this.summary,
    required this.occurrenceId,
    required this.applicationId,
  });
  final Map<String, dynamic> summary;
  final String occurrenceId;
  final String applicationId;

  @override
  Widget build(BuildContext context) {
    final value = summary['text'];
    final text = value is String ? value : 'Resumo indisponível.';
    return SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumo final',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            SelectableText(text),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              key: const Key('actionPlanFromMethod'),
              onPressed: () => Navigator.of(context).pushNamed(
                AppRoutes.actions,
                arguments: ActionRouteArguments(
                  occurrenceId: occurrenceId,
                  methodApplicationId: applicationId,
                ),
              ),
              icon: const Icon(Icons.task_alt_rounded),
              label: const Text('Registrar plano de ação'),
            ),
          ],
        ),
      );
  }
}

Widget _field(
  TextEditingController controller,
  String label, {
  int maxLines = 3,
}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        maxLines: maxLines,
      ),
    );

List<String> _splitComma(String value) => value
    .split(',')
    .map((item) => item.trim())
    .where((item) => item.isNotEmpty)
    .toList(growable: false);

PrioritizationMatrix _parseMatrix(String criteriaText, String alternativesText) {
  final criteria = criteriaText
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .map((line) {
        final parts = line.split('|').map((item) => item.trim()).toList();
        return PrioritizationCriterion(
          name: parts.isEmpty ? '' : parts.first,
          weight: parts.length > 1 ? double.tryParse(parts[1]) ?? 0 : 0,
        );
      })
      .toList(growable: false);
  final alternatives = alternativesText
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .map((line) {
        final parts = line.split('|').map((item) => item.trim()).toList();
        return PrioritizationAlternative(
          name: parts.isEmpty ? '' : parts.first,
          scores: {
            for (var index = 0; index < criteria.length; index++)
              criteria[index].name: parts.length > index + 1
                  ? double.tryParse(parts[index + 1]) ?? double.nan
                  : double.nan,
          },
        );
      })
      .toList(growable: false);
  return PrioritizationMatrix(criteria: criteria, alternatives: alternatives);
}
