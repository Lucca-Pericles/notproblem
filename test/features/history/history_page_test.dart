import 'package:agile_knowledge/app/app_routes.dart';
import 'package:agile_knowledge/features/actions/domain/action_follow_up.dart';
import 'package:agile_knowledge/features/auth/domain/app_user.dart';
import 'package:agile_knowledge/features/auth/domain/auth_repository.dart';
import 'package:agile_knowledge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:agile_knowledge/features/auth/presentation/widgets/auth_scope.dart';
import 'package:agile_knowledge/features/history/domain/history_repository.dart';
import 'package:agile_knowledge/features/history/domain/investigation_history_entry.dart';
import 'package:agile_knowledge/features/history/presentation/pages/history_detail_page.dart';
import 'package:agile_knowledge/features/history/presentation/pages/history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lista, filtra e abre o ciclo completo', (tester) async {
    final repository = _FakeHistoryRepository([entry]);
    await _pump(
      tester,
      HistoryPage(repository: repository),
      historyRepository: repository,
    );

    expect(find.text('Publicar relatório'), findsOneWidget);
    expect(find.text('20/11/2026'), findsOneWidget);
    expect(find.text('Concluída'), findsOneWidget);
    expect(find.text('Funcionou parcialmente'), findsOneWidget);

    await tester.tap(find.byKey(const Key('historyStatusFilter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Em andamento').last);
    await tester.pumpAndSettle();
    expect(repository.lastStatus, ActionFollowUpStatus.inProgress);

    await tester.tap(find.byKey(const Key('historyOutcomeFilter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Funcionou').last);
    await tester.pumpAndSettle();
    expect(repository.lastStatus, ActionFollowUpStatus.inProgress);
    expect(repository.lastOutcome, ActionOutcome.worked);

    await tester.tap(find.byKey(const Key('history-entry-follow-up-1')));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryDetailPage), findsOneWidget);
    expect(find.text('Ciclo completo da investigação'), findsOneWidget);
    expect(find.text('A revisão começou tarde.'), findsOneWidget);
    expect(find.text('A primeira revisão começou no prazo.'), findsOneWidget);
    expect(find.text(entry.lessonLearned!), findsOneWidget);
    expect(find.textContaining('30/11/2026 às 12:00'), findsWidgets);
  });

  testWidgets('trata erro, retry e estado vazio', (tester) async {
    final repository = _FakeHistoryRepository(const [])..failNext = true;
    await _pump(tester, HistoryPage(repository: repository));
    expect(find.text('Não foi possível carregar o histórico.'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nenhuma investigação encontrada para os filtros atuais.'),
      findsOneWidget,
    );
  });
}

final entry = InvestigationHistoryEntry(
  followUpId: 'follow-up-1',
  occurrenceId: 'occurrence-1',
  occurrenceTitle: 'Publicar relatório',
  project: 'Sprint 23',
  occurredOn: DateTime(2026, 11, 20),
  context: 'O relatório atrasou.',
  impact: 'A demonstração foi adiada.',
  investigationId: 'investigation-1',
  fiveWhys: const [
    'A revisão começou tarde.',
    'O revisor não foi definido.',
    'A equipe não combinou responsáveis.',
    'O planejamento não incluiu a decisão.',
    'Não havia uma lista de verificação.',
  ],
  probableCause: 'Não havia uma lista de verificação.',
  action: 'Definir uma lista de verificação.',
  responsible: 'Marina',
  dueDate: DateTime(2026, 12, 10),
  expectedResult: 'Revisões iniciadas no mesmo dia.',
  indicator: 'Tempo até a revisão',
  status: ActionFollowUpStatus.completed,
  observedResult: 'Quatro revisões começaram no mesmo dia.',
  outcome: ActionOutcome.partiallyWorked,
  evaluatedAt: DateTime.utc(2026, 11, 30, 15),
  notes: [
    InvestigationHistoryNote(
      note: 'A primeira revisão começou no prazo.',
      createdAt: DateTime.utc(2026, 11, 29, 15),
    ),
  ],
  lessonLearned: 'Definir responsáveis no planejamento evita espera.',
  learningRecordedAt: DateTime.utc(2026, 11, 30, 15),
);

class _FakeHistoryRepository implements HistoryRepository {
  _FakeHistoryRepository(this.items);
  final List<InvestigationHistoryEntry> items;
  ActionFollowUpStatus? lastStatus;
  ActionOutcome? lastOutcome;
  bool failNext = false;

  @override
  Future<List<InvestigationHistoryEntry>> listMine({
    ActionFollowUpStatus? status,
    ActionOutcome? outcome,
  }) async {
    if (failNext) {
      failNext = false;
      throw StateError('falha');
    }
    lastStatus = status;
    lastOutcome = outcome;
    return items;
  }

  @override
  Future<InvestigationHistoryEntry?> findById(String followUpId) async {
    for (final item in items) {
      if (item.followUpId == followUpId) return item;
    }
    return null;
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  HistoryRepository? historyRepository,
}) async {
  tester.view.physicalSize = const Size(1500, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = AuthController(_FakeAuthRepository());
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: AuthScope(controller: controller, child: child),
      onGenerateRoute: (settings) {
        if (settings.name != AppRoutes.historyDetail ||
            historyRepository == null) {
          return null;
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => HistoryDetailPage(
            followUpId: settings.arguments as String? ?? '',
            repository: historyRepository,
          ),
        );
      },
    ),
  );
  await tester.pumpAndSettle();
}

class _FakeAuthRepository implements AuthRepository {
  @override
  AppUser? get currentUser => const AppUser(
        id: 'user-1',
        name: 'Gustavo',
        email: 'gustavo@exemplo.com',
        isEmailConfirmed: true,
      );
  @override
  Stream<AppUser?> get authStateChanges => Stream.value(currentUser);
  @override
  Future<void> signIn({required String email, required String password}) async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<SignUpResult> signUp({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  }) async => const SignUpResult(requiresEmailConfirmation: false);
}
