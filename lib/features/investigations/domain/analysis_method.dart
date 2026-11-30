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
    title: '5 Porquês',
    summary:
        'Investiga a causa raiz de um problema por meio de perguntas encadeadas.',
    whenToUse:
        'Quando há um problema recorrente e a equipe quer chegar à origem do problema.',
    limitations:
        'Pode simplificar demais cenários complexos com múltiplas causas independentes.',
  ),
  ishikawa(
    title: 'Diagrama de Ishikawa',
    summary:
        'Organiza e visualiza possíveis causas de um problema agrupadas por categorias.',
    whenToUse:
        'Quando existem muitas causas possíveis e a equipe precisa enxergar o panorama.',
    limitations:
        'Sem priorização posterior, pode gerar uma lista ampla demais para agir de uma vez.',
  ),
  brainstorming(
    title: 'Brainstorming',
    summary:
        'Estimula a criação coletiva de ideias e alternativas sem julgamento inicial.',
    whenToUse:
        'Quando falta repertório ou novas ideias para resolver uma situação.',
    limitations:
        'Exige triagem e critérios práticos depois para não reter ideias inviáveis.',
  ),
  processMapping(
    title: 'Mapeamento de Processos',
    summary:
        'Detalha etapas, entradas, saídas e pontos de atrito de um fluxo de trabalho.',
    whenToUse:
        'Quando há falhas, gargalos ou retrabalho ao longo de um processo.',
    limitations:
        'Pode consumir tempo excessivo se detalhar etapas sem relação com o problema.',
  ),
  pdca(
    title: 'Ciclo PDCA',
    summary:
        'Estrutura Planejar (Plan), Executar (Do), Verificar (Check) e Agir (Act) em melhorias.',
    whenToUse:
        'Quando a equipe precisa testar uma mudança e verificar se o resultado funcionou.',
    limitations:
        'Depende de critérios claros de verificação para não virar só tentativa e erro.',
  ),
  prioritizationMatrix(
    title: 'Matriz de Priorização',
    summary:
        'Ajuda a ordenar demandas ou ações com base em critérios como impacto e esforço.',
    whenToUse:
        'Quando há várias frentes abertas e falta clareza sobre o que atacar primeiro.',
    limitations:
        'A qualidade da ordem depende de estimativas realistas de impacto e esforço.',
  );

  const AnalysisMethodType({
    required this.title,
    required this.summary,
    required this.whenToUse,
    required this.limitations,
  });

  final String title;
  final String summary;
  final String whenToUse;
  final String limitations;
}

class MethodRecommendationService {
  const MethodRecommendationService();

  List<AnalysisMethodType> recommendFor(ProblemSituationType situation) {
    switch (situation) {
      case ProblemSituationType.recurringProblem:
        return const [
          AnalysisMethodType.fiveWhys,
          AnalysisMethodType.ishikawa,
        ];
      case ProblemSituationType.manyCauses:
        return const [
          AnalysisMethodType.ishikawa,
          AnalysisMethodType.fiveWhys,
        ];
      case ProblemSituationType.lackOfIdeas:
        return const [
          AnalysisMethodType.brainstorming,
        ];
      case ProblemSituationType.flawedProcess:
        return const [
          AnalysisMethodType.processMapping,
          AnalysisMethodType.pdca,
        ];
      case ProblemSituationType.needToTestImprovements:
        return const [
          AnalysisMethodType.pdca,
        ];
      case ProblemSituationType.lackOfPrioritization:
        return const [
          AnalysisMethodType.prioritizationMatrix,
        ];
    }
  }
}