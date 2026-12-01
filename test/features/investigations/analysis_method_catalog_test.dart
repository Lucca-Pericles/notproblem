import 'package:agile_knowledge/features/investigations/domain/analysis_method_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final active = AnalysisMethodCatalogEntry(
    code: 'ishikawa',
    title: 'Diagrama de Ishikawa',
    purpose: 'Organizar causas possíveis.',
    limitations: 'Precisa de priorização posterior.',
    steps: ['Pessoas', 'Processos'],
  );

  test('método ativo expõe finalidade, limitações e etapas', () {
    expect(active.isActive, isTrue);
    expect(active.purpose, isNotEmpty);
    expect(active.limitations, isNotEmpty);
    expect(active.steps, isNotEmpty);
  });

  test('arquivamento preserva os metadados do método', () {
    final archived = active.copyWith(archivedAt: DateTime.utc(2026, 12, 1));

    expect(archived.isActive, isFalse);
    expect(archived.code, active.code);
    expect(archived.steps, active.steps);
  });

  test('catálogo rejeita códigos e etapas vazios', () {
    expect(
      () => AnalysisMethodCatalogEntry(
        code: ' ',
        title: 'Método',
        purpose: 'Finalidade',
        limitations: 'Limitações',
        steps: const ['Etapa'],
      ),
      throwsArgumentError,
    );
    expect(
      () => AnalysisMethodCatalogEntry(
        code: 'method',
        title: 'Método',
        purpose: 'Finalidade',
        limitations: 'Limitações',
        steps: const [],
      ),
      throwsArgumentError,
    );
  });
}
