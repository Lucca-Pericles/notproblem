import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/ai_repository.dart';

class AiSuggestions extends StatefulWidget {
  const AiSuggestions({
    required this.repository,
    required this.request,
    required this.enabled,
    this.planFields = const {},
    super.key,
  });

  final AiRepository repository;
  final AiRequest request;
  final bool enabled;
  final Map<String, TextEditingController> planFields;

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
      if (mounted) setState(() => _suggestion = result);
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
    final controller = widget.planFields[field]!;
    if (controller.text.trim().isNotEmpty) {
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
            Text(task == AiTask.plan
                ? 'Escolha o que aplicar ao rascunho. Confira antes de salvar.'
                : 'Sugestão da IA. Valide com a equipe.'),
            for (final entry in suggestion.entries) ...[
              const SizedBox(height: AppSpacing.md),
              Text(task.fields[entry.key]!,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.xs),
              Text(entry.value),
              if (widget.planFields.containsKey(entry.key))
                TextButton(
                  key: Key('aiApply-${entry.key}'),
                  onPressed: widget.enabled ? () => _apply(entry.key, entry.value) : null,
                  child: Text('Usar ${task.fields[entry.key]!.toLowerCase()}'),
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
