enum AiTask {
  recommend('Recomendar método', {
    'methodCode': 'Método sugerido',
    'reason': 'Por que usar',
    'firstStep': 'Primeiro passo',
  }),
  ishikawa('Sugerir causas', {
    'people': 'Pessoas',
    'processes': 'Processos',
    'machines': 'Máquinas',
    'materials': 'Materiais',
    'measurements': 'Medidas',
    'environment': 'Ambiente',
  }),
  pdca('Sugerir etapas', {
    'plan': 'Plan · Planejar',
    'do': 'Do · Executar',
    'check': 'Check · Verificar',
    'act': 'Act · Agir',
  }),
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
  const AiRequest._(
    this.task,
    this.occurrenceId, {
    this.step,
    this.analysisId,
    this.source,
    this.planId,
    this.situation,
  });

  const AiRequest.recommend(String occurrenceId, String situation)
      : this._(AiTask.recommend, occurrenceId, situation: situation);

  const AiRequest.ishikawa(String occurrenceId, String applicationId)
      : this._(AiTask.ishikawa, occurrenceId, analysisId: applicationId);

  const AiRequest.pdca(String occurrenceId, String applicationId)
      : this._(AiTask.pdca, occurrenceId, analysisId: applicationId);

  const AiRequest.question(String occurrenceId, int step)
      : this._(AiTask.question, occurrenceId, step: step);

  factory AiRequest.plan(String occurrenceId,
      {String? investigationId, String? methodId}) {
    assert((investigationId == null) != (methodId == null));
    return AiRequest._(
      AiTask.plan,
      occurrenceId,
      analysisId: investigationId ?? methodId,
      source: methodId == null ? 'five_whys' : 'method',
    );
  }

  const AiRequest.review(String occurrenceId, String planId)
      : this._(AiTask.review, occurrenceId, planId: planId);

  final AiTask task;
  final String occurrenceId;
  final int? step;
  final String? analysisId;
  final String? source;
  final String? planId;
  final String? situation;

  Map<String, Object> toJson() => {
        'task': task.name,
        'occurrenceId': occurrenceId,
        if (step case final value?) 'step': value,
        if (analysisId case final value?) 'analysisId': value,
        if (source case final value?) 'source': value,
        if (planId case final value?) 'planId': value,
        if (situation case final value?) 'situation': value,
      };
}

class AiLimitReached implements Exception {
  const AiLimitReached();
}

abstract interface class AiRepository {
  Future<Map<String, String>> suggest(AiRequest request);
}
