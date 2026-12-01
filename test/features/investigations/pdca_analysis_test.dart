import 'package:agile_knowledge/features/investigations/domain/pdca_analysis.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exige conteúdo em Plan, Do, Check e Act', () {
    const analysis = PdcaAnalysis(
      plan: 'Definir checklist',
      doStep: '',
      check: '',
      act: '',
    );

    expect(analysis.isValid, isFalse);
    expect(
      analysis.validationErrors,
      containsAll([
        'Preencha a etapa Do.',
        'Preencha a etapa Check.',
        'Preencha a etapa Act.',
      ]),
    );
  });

  test('serializa, restaura e resume as quatro etapas', () {
    const analysis = PdcaAnalysis(
      plan: 'Definir checklist',
      doStep: 'Testar na Sprint 4',
      check: 'Tempo de revisão caiu para um dia',
      act: 'Adotar o checklist como padrão',
    );

    final restored = PdcaAnalysis.fromJson(analysis.toJson());

    expect(restored.isValid, isTrue);
    expect(restored.toJson(), analysis.toJson());
    expect(
      restored.finalSummary,
      'Plan: Definir checklist\n'
      'Do: Testar na Sprint 4\n'
      'Check: Tempo de revisão caiu para um dia\n'
      'Act: Adotar o checklist como padrão',
    );
  });
}

