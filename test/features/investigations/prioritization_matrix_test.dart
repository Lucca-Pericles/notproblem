import 'package:agile_knowledge/features/investigations/domain/prioritization_matrix.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const criteria = [
    PrioritizationCriterion(name: 'Impacto', weight: 2),
    PrioritizationCriterion(name: 'Esforço', weight: 1),
  ];

  test('exige duas alternativas, um critério e pesos positivos', () {
    const matrix = PrioritizationMatrix(
      criteria: [PrioritizationCriterion(name: 'Impacto', weight: 0)],
      alternatives: [
        PrioritizationAlternative(
          name: 'A',
          scores: {'Impacto': 8},
        ),
      ],
    );

    expect(matrix.isValid, isFalse);
    expect(
      matrix.validationErrors,
      containsAll([
        'Cadastre pelo menos duas alternativas.',
        'Use pesos maiores que zero.',
      ]),
    );
  });

  test('rejeita notas ausentes ou fora da faixa de zero a dez', () {
    const matrix = PrioritizationMatrix(
      criteria: criteria,
      alternatives: [
        PrioritizationAlternative(
          name: 'A',
          scores: {'Impacto': 11, 'Esforço': 5},
        ),
        PrioritizationAlternative(
          name: 'B',
          scores: {'Impacto': 8},
        ),
      ],
    );

    expect(matrix.isValid, isFalse);
    expect(
      matrix.validationErrors,
      contains('Use notas entre 0 e 10 para todos os critérios.'),
    );
  });

  test('calcula ranking ponderado e mantém ordem original no empate', () {
    const matrix = PrioritizationMatrix(
      criteria: criteria,
      alternatives: [
        PrioritizationAlternative(
          name: 'Corrigir autenticação',
          scores: {'Impacto': 10, 'Esforço': 4},
        ),
        PrioritizationAlternative(
          name: 'Melhorar dashboard',
          scores: {'Impacto': 7, 'Esforço': 9},
        ),
        PrioritizationAlternative(
          name: 'Empate posterior',
          scores: {'Impacto': 10, 'Esforço': 4},
        ),
      ],
    );

    final ranking = matrix.ranking;

    expect(ranking.map((item) => item.name), [
      'Corrigir autenticação',
      'Empate posterior',
      'Melhorar dashboard',
    ]);
    expect(ranking.first.weightedScore, 8);
    expect(ranking.last.weightedScore, closeTo(23 / 3, 0.0001));
  });

  test('serializa, restaura e inclui ranking no resumo final', () {
    const matrix = PrioritizationMatrix(
      criteria: criteria,
      alternatives: [
        PrioritizationAlternative(
          name: 'A',
          scores: {'Impacto': 9, 'Esforço': 3},
        ),
        PrioritizationAlternative(
          name: 'B',
          scores: {'Impacto': 6, 'Esforço': 6},
        ),
      ],
    );

    final restored = PrioritizationMatrix.fromJson(matrix.toJson());

    expect(restored.toJson(), matrix.toJson());
    expect(restored.finalSummary, contains('1º A: 7.00'));
    expect(restored.finalSummary, contains('2º B: 6.00'));
    expect(restored.finalSummary, contains('Recomendação: A'));
  });
}

