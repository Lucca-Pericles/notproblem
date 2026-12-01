import 'package:flutter_test/flutter_test.dart';
import 'package:agile_knowledge/features/investigations/domain/analysis_method.dart';
import 'package:agile_knowledge/features/investigations/domain/analysis_method_catalog.dart';

void main() {
  const service = MethodRecommendationService();

  final registeredMethods = [
    AnalysisMethodCatalogEntry(
      code: 'five_whys',
      title: '5 Porquês',
      purpose: 'Investigar causa raiz.',
      limitations: 'Pode simplificar cenários complexos.',
      steps: ['Perguntar por quê'],
    ),
    AnalysisMethodCatalogEntry(
      code: 'ishikawa',
      title: 'Ishikawa',
      purpose: 'Organizar causas.',
      limitations: 'Exige priorização posterior.',
      steps: ['Listar causas'],
    ),
    AnalysisMethodCatalogEntry(
      code: 'pdca',
      title: 'PDCA',
      purpose: 'Testar melhorias.',
      limitations: 'Exige critérios mensuráveis.',
      steps: ['Plan', 'Do', 'Check', 'Act'],
    ),
    AnalysisMethodCatalogEntry(
      code: 'prioritization_matrix',
      title: 'Matriz de Priorização',
      purpose: 'Ordenar alternativas.',
      limitations: 'Depende de estimativas confiáveis.',
      steps: ['Pontuar alternativas'],
    ),
  ];

  test('recomenda 5 Porquês como principal para problema recorrente', () {
    final recommendations = service.recommendFor(
      ProblemSituationType.recurringProblem,
      registeredMethods: registeredMethods,
    );

    expect(recommendations.first.code, 'five_whys');
  });

  test('recomenda Ishikawa como principal quando há muitas causas possíveis', () {
    final recommendations = service.recommendFor(
      ProblemSituationType.manyCauses,
      registeredMethods: registeredMethods,
    );

    expect(recommendations.first.code, 'ishikawa');
  });

  test('recomenda PDCA quando é preciso testar melhorias', () {
    final recommendations = service.recommendFor(
      ProblemSituationType.needToTestImprovements,
      registeredMethods: registeredMethods,
    );

    expect(recommendations.map((method) => method.code), contains('pdca'));
  });

  test('não recomenda método que não está cadastrado', () {
    final recommendations = service.recommendFor(
      ProblemSituationType.lackOfIdeas,
      registeredMethods: registeredMethods,
    );

    expect(recommendations, isEmpty);
  });

  test('não recomenda método arquivado', () {
    final recommendations = service.recommendFor(
      ProblemSituationType.manyCauses,
      registeredMethods: [
        ...registeredMethods.where((method) => method.code != 'ishikawa'),
        registeredMethods[1].copyWith(
          archivedAt: DateTime.utc(2026, 12, 1),
        ),
      ],
    );

    expect(recommendations.map((method) => method.code), isNot(contains('ishikawa')));
    expect(recommendations.first.code, 'five_whys');
  });

  test('todo método possui título, resumo, quando usar e limitações preenchidos', () {
    for (final method in AnalysisMethodType.values) {
      expect(method.title.trim().isNotEmpty, isTrue);
      expect(method.summary.trim().isNotEmpty, isTrue);
      expect(method.whenToUse.trim().isNotEmpty, isTrue);
      expect(method.limitations.trim().isNotEmpty, isTrue);
    }
  });
}
