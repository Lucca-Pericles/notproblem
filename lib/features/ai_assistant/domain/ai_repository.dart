enum AiTask {
  question('Sugerir pergunta', {
    'question': 'Pergunta para aprofundar',
    'evidence': 'Evidência a consultar',
  }),
  plan('Sugerir plano', {
    'probableCause': 'Causa provável',
    'action': 'Ação de melhoria',
    'expectedResult': 'Resultado esperado',
    'indicator': 'Indicador',
  }),
  review('Revisar com IA', {
    'consistency': 'Coerência do plano',
    'gap': 'Ponto de atenção',
    'verification': 'Como verificar',
  });

  const AiTask(this.label, this.fields);

  final String label;
  final Map<String, String> fields;
}

class AiRequest {
  const AiRequest.question(this.occurrenceId, int step)
      : task = AiTask.question,
        _step = step,
        _analysisId = null,
        _source = null,
        _planId = null;

  AiRequest.plan(this.occurrenceId, {String? investigationId, String? methodId})
      : assert((investigationId == null) != (methodId == null)),
        task = AiTask.plan,
        _analysisId = investigationId ?? methodId,
        _source = methodId == null ? 'five_whys' : 'method',
        _step = null,
        _planId = null;

  const AiRequest.review(this.occurrenceId, String planId)
      : task = AiTask.review,
        _planId = planId,
        _analysisId = null,
        _source = null,
        _step = null;

  final AiTask task;
  final String occurrenceId;
  final int? _step;
  final String? _analysisId;
  final String? _source;
  final String? _planId;

  Map<String, Object> toJson() => {
        'task': task.name,
        'occurrenceId': occurrenceId,
        if (_step != null) 'step': _step,
        if (_analysisId != null) 'analysisId': _analysisId,
        if (_source != null) 'source': _source,
        if (_planId != null) 'planId': _planId,
      };
}

class AiLimitReached implements Exception {
  const AiLimitReached();
}

abstract interface class AiRepository {
  Future<Map<String, String>> suggest(AiRequest request);
}
