import 'package:agile_knowledge/features/investigations/domain/ishikawa_analysis.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const causes = {
    IshikawaCategory.people: ['Revisor não definido'],
    IshikawaCategory.processes: ['Checklist ausente'],
    IshikawaCategory.machines: <String>[],
    IshikawaCategory.materials: <String>[],
    IshikawaCategory.measurements: <String>[],
    IshikawaCategory.environment: <String>[],
  };

  test('exige ao menos uma causa e uma causa priorizada cadastrada', () {
    final empty = IshikawaAnalysis.empty(problem: 'Entrega atrasada');
    final unknownPriority = IshikawaAnalysis(
      problem: 'Entrega atrasada',
      causes: causes,
      prioritizedCause: 'Causa inexistente',
    );

    expect(empty.isValid, isFalse);
    expect(empty.validationErrors, contains('Registre pelo menos uma causa.'));
    expect(unknownPriority.isValid, isFalse);
    expect(
      unknownPriority.validationErrors,
      contains('Selecione uma causa priorizada entre as causas registradas.'),
    );
  });

  test('serializa, restaura e resume as seis categorias de forma determinística',
      () {
    final analysis = IshikawaAnalysis(
      problem: 'Entrega atrasada',
      causes: causes,
      prioritizedCause: 'Checklist ausente',
    );

    final restored = IshikawaAnalysis.fromJson(analysis.toJson());

    expect(restored.isValid, isTrue);
    expect(restored.toJson(), analysis.toJson());
    expect(
      restored.finalSummary,
      'Problema: Entrega atrasada\n'
      'Pessoas: Revisor não definido\n'
      'Processos: Checklist ausente\n'
      'Máquinas: Nenhuma causa registrada\n'
      'Materiais: Nenhuma causa registrada\n'
      'Medidas: Nenhuma causa registrada\n'
      'Ambiente: Nenhuma causa registrada\n'
      'Causa priorizada: Checklist ausente',
    );
  });
}

