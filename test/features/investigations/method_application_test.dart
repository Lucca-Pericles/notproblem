import 'package:agile_knowledge/features/investigations/domain/method_application.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('aplicação antiga continua legível independentemente do catálogo', () {
    final application = MethodApplication(
      id: 'application-id',
      occurrenceId: 'occurrence-id',
      methodCode: 'ishikawa',
      status: MethodApplicationStatus.completed,
      answers: const {
        'categories': {'Pessoas': ['Causa']},
      },
      finalSummary: const {'priorityCause': 'Causa'},
    );

    expect(application.methodCode, 'ishikawa');
    expect(application.isCompleted, isTrue);
    expect(application.finalSummary?['priorityCause'], 'Causa');
  });

  test('conclusão exige resumo final', () {
    expect(
      () => MethodApplication(
        id: 'application-id',
        occurrenceId: 'occurrence-id',
        methodCode: 'pdca',
        status: MethodApplicationStatus.completed,
        answers: const {'plan': 'Planejar'},
      ),
      throwsArgumentError,
    );
  });

  test('rascunho aceita respostas parciais e imutáveis', () {
    final source = <String, dynamic>{'plan': 'Planejar'};
    final application = MethodApplication(
      id: 'application-id',
      occurrenceId: 'occurrence-id',
      methodCode: 'pdca',
      status: MethodApplicationStatus.draft,
      answers: source,
    );
    source['plan'] = 'Alterado externamente';

    expect(application.answers['plan'], 'Planejar');
  });
}
