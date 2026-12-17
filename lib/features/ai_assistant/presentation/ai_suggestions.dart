import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/ai_repository.dart';

class AiSuggestions extends StatefulWidget {
  const AiSuggestions({
    required this.repository,
    required this.request,
    required this.enabled,
    this.fields = const {},
    this.methodTitles = const {},
    this.onOpenMethod,
    super.key,
  });

  final AiRepository repository;
  final AiRequest request;
  final bool enabled;
  final Map<String, TextEditingController> fields;
  final Map<String, String> methodTitles;
  final ValueChanged<String>? onOpenMethod;

  @override
  State<AiSuggestions> createState() => _AiSuggestionsState();
}

class _AiSuggestionsState extends State<AiSuggestions> {
  bool _loading = false;
  String? _error;
  Map<String, String>? _suggestion;

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.repository.suggest(widget.request);
      if (!mounted) return;
      if (widget.request.task == AiTask.recommend &&
          !widget.methodTitles.containsKey(result['methodCode'])) {
        setState(() => _error = 'Método indisponível. Atualize o catálogo.');
        return;
      }
      setState(() => _suggestion = result);
    } on AiLimitReached {
      if (mounted) {
        setState(() => _error = 'Limite diário de IA atingido. Tente amanhã.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'IA indisponível. Continue manualmente ou tente de novo.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _apply(String field, String value) async {
    final controller = widget.fields[field]!;
    final existing = controller.text.trim();
    if (widget.request.task == AiTask.ishikawa) {
      final causes = existing.split(',').map((item) => item.trim().toLowerCase());
      if (causes.contains(value.toLowerCase())) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Essa causa já está na categoria.')),
        );
        return;
      }
      if (existing.isNotEmpty) {
        value = existing.endsWith(',') ? '$existing $value' : '$existing, $value';
      }
    } else if (existing.isNotEmpty) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Substituir texto atual?'),
          content: SingleChildScrollView(child: Text(controller.text)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Manter atual'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Substituir'),
            ),
          ],
        ),
      );
      if (!mounted || !widget.enabled || replace != true) return;
    }
    controller.text = value;
    setState(() {
      _suggestion = Map.of(_suggestion!)..remove(field);
      if (_suggestion!.isEmpty) _suggestion = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Rascunho atualizado. Revise antes de salvar.')));
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.request.task;
    final suggestion = _suggestion;
    final description = switch (task) {
      AiTask.recommend => 'a ocorrência e a situação selecionada',
      AiTask.ishikawa || AiTask.pdca => 'a ocorrência e o último rascunho salvo',
      AiTask.question => 'a ocorrência e as respostas anteriores',
      AiTask.plan => 'a ocorrência e a análise concluída',
      AiTask.review => 'a ocorrência, a análise e o plano salvo',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.infoSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text('Assistente · Gemini',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (suggestion == null) ...[
            Text('Ao solicitar, você envia $description ao Gemini. Evite dados sensíveis.'),
            if (task == AiTask.ishikawa || task == AiTask.pdca) ...[
              const SizedBox(height: AppSpacing.xs),
              const Text('Salve o rascunho para incluir as últimas edições.'),
            ],
            const SizedBox(height: AppSpacing.sm),
            if (_loading) ...[
              const LinearProgressIndicator(),
              Semantics(
                liveRegion: true,
                child: const Text('Preparando sugestão…'),
              ),
            ] else ...[
              if (_error != null)
                Semantics(liveRegion: true, child: Text(_error!)),
              OutlinedButton(
                key: Key('aiRequest-${task.name}'),
                onPressed: widget.enabled ? _generate : null,
                child: Text(_error == null ? task.label : 'Tentar novamente'),
              ),
            ],
          ] else ...[
            Text(switch (task) {
              AiTask.ishikawa => 'Adicione hipóteses às categorias e escolha a causa prioritária com a equipe.',
              AiTask.pdca => 'Use como roteiro. Registre a execução e os resultados reais antes de concluir.',
              AiTask.plan => 'Escolha o que aplicar ao rascunho. Confira antes de salvar.',
              _ => 'Sugestão da IA. Valide com a equipe.',
            }),
            for (final entry in suggestion.entries) ...[
              const SizedBox(height: AppSpacing.md),
              Text(task.fields[entry.key]!,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.xs),
              Text(entry.key == 'methodCode'
                  ? widget.methodTitles[entry.value]!
                  : entry.value),
              if (widget.fields.containsKey(entry.key))
                TextButton(
                  key: Key('aiApply-${entry.key}'),
                  onPressed: widget.enabled ? () => _apply(entry.key, entry.value) : null,
                  child: Text(switch (task) {
                    AiTask.ishikawa => 'Adicionar em ${task.fields[entry.key]}',
                    AiTask.pdca => 'Usar em ${task.fields[entry.key]}',
                    _ => 'Usar ${task.fields[entry.key]!.toLowerCase()}',
                  }),
                ),
            ],
            if (task == AiTask.recommend && widget.onOpenMethod != null) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                key: const Key('aiOpenMethod'),
                onPressed: () => widget.onOpenMethod!(suggestion['methodCode']!),
                child: const Text('Abrir método sugerido'),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => setState(() => _suggestion = null),
              child: const Text('Dispensar sugestões'),
            ),
          ],
        ],
      ),
    );
  }
}
