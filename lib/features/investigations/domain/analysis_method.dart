import 'analysis_method_catalog.dart';

enum ProblemSituationType {
  recurringProblem('Problema recorrente'),
  manyCauses('Muitas causas possíveis'),
  lackOfIdeas('Falta de ideias ou alternativas'),
  flawedProcess('Processo com falhas'),
  needToTestImprovements('Necessidade de testar melhorias'),
  lackOfPrioritization('Falta de organização das prioridades');

  const ProblemSituationType(this.label);

  final String label;
}

enum AnalysisMethodType {
  fiveWhys(
    code: 'five_whys',
    title: '5 Porquês',
    summary:
        'Investiga a causa raiz de um problema por meio de perguntas encadeadas.',
    whenToUse:
        'Quando há um problema recorrente e a equipe quer chegar à origem do problema.',
    limitations:
        'Pode simplificar demais cenários complexos com múltiplas causas independentes.',
  ),
  ishikawa(
    code: 'ishikawa',
    title: 'Diagrama de Ishikawa',
    summary:
        'Organiza e visualiza possíveis causas de um problema agrupadas por categorias.',
    whenToUse:
        'Quando existem muitas causas possíveis e a equipe precisa enxergar o panorama.',
    limitations:
        'Sem priorização posterior, pode gerar uma lista ampla demais para agir de uma vez.',
  ),
  brainstorming(
    code: 'brainstorming',
    title: 'Brainstorming',
    summary:
        'Estimula a criação coletiva de ideias e alternativas sem julgamento inicial.',
    whenToUse:
        'Quando falta repertório ou novas ideias para resolver uma situação.',
    limitations:
        'Exige triagem e critérios práticos depois para não reter ideias inviáveis.',
  ),
  processMapping(
    code: 'process_mapping',
    title: 'Mapeamento de Processos',
    summary:
        'Detalha etapas, entradas, saídas e pontos de atrito de um fluxo de trabalho.',
    whenToUse:
        'Quando há falhas, gargalos ou retrabalho ao longo de um processo.',
    limitations:
        'Pode consumir tempo excessivo se detalhar etapas sem relação com o problema.',
  ),
  pdca(
    code: 'pdca',
    title: 'Ciclo PDCA',
    summary:
        'Estrutura Planejar (Plan), Executar (Do), Verificar (Check) e Agir (Act) em melhorias.',
    whenToUse:
        'Quando a equipe precisa testar uma mudança e verificar se o resultado funcionou.',
    limitations:
        'Depende de critérios claros de verificação para não virar só tentativa e erro.',
  ),
  prioritizationMatrix(
    code: 'prioritization_matrix',
    title: 'Matriz de Priorização',
    summary:
        'Ajuda a ordenar demandas ou ações com base em critérios como impacto e esforço.',
    whenToUse:
        'Quando há várias frentes abertas e falta clareza sobre o que atacar primeiro.',
    limitations:
        'A qualidade da ordem depende de estimativas realistas de impacto e esforço.',
  );

  const AnalysisMethodType({
    required this.code,
    required this.title,
    required this.summary,
    required this.whenToUse,
    required this.limitations,
  });

  final String code;
  final String title;
  final String summary;
  final String whenToUse;
  final String limitations;
}

class MethodRecommendationService {
  const MethodRecommendationService();

  List<AnalysisMethodCatalogEntry> recommendFor(
    ProblemSituationType situation, {
    required Iterable<AnalysisMethodCatalogEntry> registeredMethods,
  }) {
    final activeByCode = <String, AnalysisMethodCatalogEntry>{
      for (final method in registeredMethods)
        if (method.isActive) method.code: method,
    };
    final preferences = switch (situation) {
      ProblemSituationType.recurringProblem => const [
          AnalysisMethodType.fiveWhys,
          AnalysisMethodType.ishikawa,
        ],
      ProblemSituationType.manyCauses => const [
          AnalysisMethodType.ishikawa,
          AnalysisMethodType.fiveWhys,
        ],
      ProblemSituationType.lackOfIdeas => const [
          AnalysisMethodType.brainstorming,
        ],
      ProblemSituationType.flawedProcess => const [
          AnalysisMethodType.processMapping,
          AnalysisMethodType.pdca,
        ],
      ProblemSituationType.needToTestImprovements => const [
          AnalysisMethodType.pdca,
        ],
      ProblemSituationType.lackOfPrioritization => const [
          AnalysisMethodType.prioritizationMatrix,
        ],
    };

    return [
      for (final preference in preferences)
        if (activeByCode[preference.code] case final method?) method,
    ];
  }
}
