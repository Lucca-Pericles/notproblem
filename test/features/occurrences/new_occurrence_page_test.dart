import 'package:agile_knowledge/app/app_routes.dart';
import 'package:agile_knowledge/features/auth/domain/app_user.dart';
import 'package:agile_knowledge/features/auth/domain/auth_repository.dart';
import 'package:agile_knowledge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:agile_knowledge/features/auth/presentation/widgets/auth_scope.dart';
import 'package:agile_knowledge/features/occurrences/domain/occurrence.dart';
import 'package:agile_knowledge/features/occurrences/domain/occurrence_repository.dart';
import 'package:agile_knowledge/features/occurrences/presentation/pages/new_occurrence_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('registra ocorrência e abre o detalhe criado', (tester) async {
    final repository = _FakeOccurrenceRepository();
    Object? detailArguments;
    final controller = AuthController(_FakeAuthRepository());
    addTearDown(controller.dispose);

    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScope(
          controller: controller,
          child: NewOccurrencePage(repository: repository),
        ),
        onGenerateRoute: (settings) {
          if (settings.name != AppRoutes.occurrenceDetail) return null;
          detailArguments = settings.arguments;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const Scaffold(body: Text('Detalhe da ocorrência')),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('occurrenceTitle')),
      '  Publicar relatório  ',
    );
    await tester.enterText(
      find.byKey(const Key('occurrenceProject')),
      '  Sprint 24  ',
    );
    await tester.tap(find.byKey(const Key('occurrenceDate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('occurrenceContext')),
      '  A revisão começou depois do prazo combinado.  ',
    );
    await tester.enterText(
      find.byKey(const Key('occurrenceImpact')),
      '  A demonstração precisou ser reagendada.  ',
    );

    await tester.ensureVisible(find.byKey(const Key('occurrenceSubmit')));
    await tester.tap(find.byKey(const Key('occurrenceSubmit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Ocorrência registrada'), findsOneWidget);
    expect(repository.created, isNotNull);
    expect(repository.created!.title, 'Publicar relatório');
    expect(repository.created!.project, 'Sprint 24');
    expect(
      repository.created!.context,
      'A revisão começou depois do prazo combinado.',
    );
    expect(
      repository.created!.impact,
      'A demonstração precisou ser reagendada.',
    );
    expect(repository.created!.status, OccurrenceStatus.registered);

    await tester.tap(find.text('Ver detalhe'));
    await tester.pumpAndSettle();

    expect(detailArguments, 'occurrence-created');
    expect(find.text('Detalhe da ocorrência'), findsOneWidget);
  });
}

class _FakeOccurrenceRepository implements OccurrenceRepository {
  Occurrence? created;

  @override
  Future<void> delete(String id) async {
    if (created?.id == id) created = null;
  }

  @override
  Future<Occurrence> create(NewOccurrence occurrence) async {
    created = Occurrence(
      id: 'occurrence-created',
      title: occurrence.title.trim(),
      project: occurrence.project.trim(),
      occurredOn: occurrence.occurredOn,
      context: occurrence.context.trim(),
      impact: occurrence.impact.trim(),
      status: OccurrenceStatus.registered,
    );
    return created!;
  }

  @override
  Future<Occurrence?> getById(String id) async =>
      created?.id == id ? created : null;

  @override
  Future<List<Occurrence>> listMine() async => [if (created != null) created!];

  @override
  Future<Occurrence> updateContext(String id, String context) async {
    throw UnimplementedError();
  }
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
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<SignUpResult> signUp({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  }) async =>
      const SignUpResult(requiresEmailConfirmation: false);
}
