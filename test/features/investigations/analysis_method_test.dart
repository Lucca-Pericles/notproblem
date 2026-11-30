import 'package:flutter_test/flutter_test.dart';
import 'package:agile_knowledge/features/investigations/domain/analysis_method.dart';

void main() {
  const service = MethodRecommendationService();

  test('recomenda 5 Porquês como principal para problema recorrente', () {
    final recommendations =
        service.recommendFor(ProblemSituationType.recurringProblem);

    expect(recommendations.first, AnalysisMethodType.fiveWhys);
  });

  test('recomenda Ishikawa como principal quando há muitas causas possíveis', () {
    final recommendations =
        service.recommendFor(ProblemSituationType.manyCauses);

    expect(recommendations.first, AnalysisMethodType.ishikawa);
  });

  test('recomenda PDCA quando é preciso testar melhorias', () {
    final recommendations =
        service.recommendFor(ProblemSituationType.needToTestImprovements);

    expect(recommendations, contains(AnalysisMethodType.pdca));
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