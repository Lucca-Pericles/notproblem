import 'dart:async';

import 'package:agile_knowledge/app/agile_knowledge_app.dart';
import 'package:agile_knowledge/app/app_routes.dart';
import 'package:agile_knowledge/core/time/app_date.dart';
import 'package:agile_knowledge/features/actions/domain/action_plan.dart';
import 'package:agile_knowledge/features/ai_assistant/data/supabase_ai_repository.dart';
import 'package:agile_knowledge/features/ai_assistant/domain/ai_repository.dart';
import 'package:agile_knowledge/features/occurrences/domain/occurrence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../actions/action_plan_test.dart' as actions;
import '../investigations/five_whys_investigation_test.dart' as whys;

class _Assistant implements AiRepository {
  final requests = <AiRequest>[];
  Future<Map<String, String>>? next;

  @override
  Future<Map<String, String>> suggest(AiRequest request) {
    requests.add(request);
    return next ?? Future.value({
      for (final field in request.task.fields.keys) field: 'Sugestão $field',
    });
  }
}

void main() {
  final occurrence = Occurrence(
    id: 'occurrence-1',
    title: 'Relatório',
    project: 'Sprint',
    occurredOn: DateTime(2026, 11, 20),
    context: 'A revisão não terminou.',
    impact: 'Atraso da entrega.',
    status: OccurrenceStatus.investigating,
  );
  late _Assistant assistant;
  late whys.FakeFiveWhysRepository investigations;
  late actions.FakeActionPlanRepository plans;

  setUp(() {
    assistant = _Assistant();
    investigations = whys.FakeFiveWhysRepository();
    plans = actions.FakeActionPlanRepository();
  });

  Future<void> open(WidgetTester tester, String route) async {
    if (route != AppRoutes.investigations) {
      investigations.current = investigations.current.withAnswers(
        const ['Atraso', 'Revisão', 'Fila', 'Espera', 'Um revisor'],
      ).asCompleted();
    }
    await tester.pumpWidget(
      AgileKnowledgeApp(
        aiRepository: assistant,
        authRepository: whys.FakeConfirmedAuthRepository(),
        occurrenceRepository: whys.FakeOccurrenceRepository(occurrence),
        fiveWhysRepository: investigations,
        actionPlanRepository: plans,
      ),
    );
    final context = tester.element(find.byType(Scaffold).first);
    Navigator.of(context).pushNamed(route, arguments: occurrence.id);
    await tester.pumpAndSettle();
    expect(assistant.requests, isEmpty);
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final button = find.byKey(Key(key));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  String value(WidgetTester tester, String key) =>
      tester.widget<TextFormField>(find.byKey(Key(key))).controller!.text;

  test('descarta campos extras e rejeita sugestões incompletas', () {
    const parse = SupabaseAiRepository.parseSuggestion;
    expect(parse(AiTask.question, {
      'question': 'Por quê?',
      'evidence': 'Histórico',
      'extra': 'Ignorar',
    }), {'question': 'Por quê?', 'evidence': 'Histórico'});
    expect(() => parse(AiTask.plan, {}), throwsFormatException);
    expect(() => parse(AiTask.review, null), throwsFormatException);
    expect(() => parse(AiTask.question, {'question': 5}), throwsFormatException);
  });

  testWidgets('pergunta é opcional e não acompanha a próxima etapa', (tester) async {
    await open(tester, AppRoutes.investigations);
    await tap(tester, 'aiRequest-question');
    expect(find.text('Sugestão question'), findsOneWidget);
    expect(assistant.requests.single.toJson(), {
      'task': 'question', 'occurrenceId': occurrence.id, 'step': 1,
    });
    expect(value(tester, 'fiveWhysAnswer'), isEmpty);
    await tester.enterText(find.byKey(const Key('fiveWhysAnswer')), 'Atraso');
    await tap(tester, 'fiveWhysSaveAndContinue');
    expect(find.text('Sugestão question'), findsNothing);
    await tap(tester, 'aiRequest-question');
    expect(assistant.requests.last.toJson()['step'], 2);
    expect(investigations.saveCalls, 1);
  });

  testWidgets('erro de cota preserva a resposta e permite salvar', (tester) async {
    await open(tester, AppRoutes.investigations);
    await tester.enterText(find.byKey(const Key('fiveWhysAnswer')), 'Revisão');
    final pending = Completer<Map<String, String>>();
    assistant.next = pending.future;
    final button = find.byKey(const Key('aiRequest-question'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    pending.completeError(const AiLimitReached());
    await tester.pumpAndSettle();
    expect(find.textContaining('Limite diário'), findsOneWidget);
    expect(value(tester, 'fiveWhysAnswer'), 'Revisão');
    await tap(tester, 'fiveWhysSaveAndContinue');
    expect(investigations.current.answers.first, 'Revisão');
  });

  testWidgets('aplica apenas campos escolhidos e confirma substituições',
      (tester) async {
    await open(tester, AppRoutes.actions);
    await tap(tester, 'aiRequest-plan');
    expect(assistant.requests.single.toJson()['analysisId'], investigations.current.id);
    expect(value(tester, 'probableCause'), 'Um revisor');
    await tap(tester, 'aiApply-probableCause');
    await tester.tap(find.text('Manter atual'));
    await tester.pumpAndSettle();
    expect(value(tester, 'probableCause'), 'Um revisor');
    await tap(tester, 'aiApply-probableCause');
    await tester.tap(find.text('Substituir'));
    await tester.pumpAndSettle();
    expect(value(tester, 'probableCause'), 'Sugestão probableCause');
    await tap(tester, 'aiApply-action');
    expect(value(tester, 'actionDescription'), 'Sugestão action');
    expect(value(tester, 'actionExpectedResult'), isEmpty);
    expect(value(tester, 'actionResponsible'), isEmpty);
    expect(plans.createCalls, 0);
    expect(plans.updateCalls, 0);
  });

  testWidgets('revisão consulta o plano salvo sem concluir', (tester) async {
    plans.current = ActionPlan(
      id: 'plan-1',
      occurrenceId: occurrence.id,
      investigationId: investigations.current.id,
      probableCause: 'Fila',
      action: 'Distribuir revisões',
      responsible: 'Equipe',
      dueDate: saoPauloToday(),
      expectedResult: 'Reduzir a fila',
      indicator: 'Tempo de espera',
      status: ActionPlanStatus.draft,
    );
    await open(tester, AppRoutes.investigationReview);
    await tap(tester, 'aiRequest-review');
    expect(assistant.requests.single.toJson()['planId'], 'plan-1');
    expect(find.text('Sugestão gap'), findsOneWidget);
    expect(plans.current!.status, ActionPlanStatus.draft);
    expect(find.byKey(const Key('concludeInvestigation')), findsOneWidget);
  });
}
