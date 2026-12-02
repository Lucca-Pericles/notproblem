import 'package:agile_knowledge/app/app_routes.dart';
import 'package:agile_knowledge/features/auth/domain/app_user.dart';
import 'package:agile_knowledge/features/auth/domain/auth_repository.dart';
import 'package:agile_knowledge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:agile_knowledge/features/auth/presentation/widgets/auth_scope.dart';
import 'package:agile_knowledge/features/occurrences/domain/occurrence.dart';
import 'package:agile_knowledge/features/occurrences/domain/occurrence_repository.dart';
import 'package:agile_knowledge/features/occurrences/presentation/pages/occurrence_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('confirma e exclui somente a ocorrência aberta', (tester) async {
    final repository = _FakeOccurrenceRepository();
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
          child: OccurrenceDetailPage(
            occurrenceId: repository.occurrence.id,
            repository: repository,
          ),
        ),
        onGenerateRoute: (settings) {
          if (settings.name != AppRoutes.occurrences) return null;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const Scaffold(body: Text('Lista de ocorrências')),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('deleteOccurrence')));
    await tester.tap(find.byKey(const Key('deleteOccurrence')));
    await tester.pumpAndSettle();

    expect(find.text('Excluir ocorrência?'), findsOneWidget);
    expect(repository.deletedId, isNull);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.deletedId, isNull);

    await tester.tap(find.byKey(const Key('deleteOccurrence')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmDeleteOccurrence')));
    await tester.pumpAndSettle();

    expect(repository.deletedId, repository.occurrence.id);
    expect(find.text('Lista de ocorrências'), findsOneWidget);
  });
}

class _FakeOccurrenceRepository implements OccurrenceRepository {
  final occurrence = Occurrence(
    id: 'occurrence-1',
    title: 'Falha na entrega',
    project: 'Sprint 3',
    occurredOn: DateTime(2026, 12, 1),
    context: 'A entrega não foi publicada no horário esperado.',
    impact: 'A demonstração ficou indisponível.',
    status: OccurrenceStatus.registered,
  );

  String? deletedId;

  @override
  Future<Occurrence> create(NewOccurrence occurrence) =>
      throw UnimplementedError();

  @override
  Future<void> delete(String id) async {
    deletedId = id;
  }

  @override
  Future<Occurrence?> getById(String id) async =>
      id == occurrence.id ? occurrence : null;

  @override
  Future<List<Occurrence>> listMine() async => [occurrence];

  @override
  Future<Occurrence> updateContext(String id, String context) =>
      throw UnimplementedError();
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
  Future<void> signIn(
      {required String email, required String password}) async {}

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
