import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agile_knowledge/features/auth/domain/app_user.dart';
import 'package:agile_knowledge/features/auth/domain/auth_repository.dart';
import 'package:agile_knowledge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:agile_knowledge/features/auth/presentation/widgets/auth_scope.dart';
import 'package:agile_knowledge/features/learning_records/domain/learning_record.dart';
import 'package:agile_knowledge/features/learning_records/domain/learning_record_repository.dart';
import 'package:agile_knowledge/features/learning_records/presentation/pages/learning_records_page.dart';

class _FakeLearningRecordRepository implements LearningRecordRepository {
  final List<LearningRecord> items = [];

  @override
  Future<List<LearningRecord>> fetchAll() async => List.unmodifiable(items);

  @override
  Future<LearningRecord?> findById(String id) async {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<LearningRecord> create(LearningRecord record) async {
    items.add(record);
    return record;
  }

  @override
  Future<LearningRecord> update(LearningRecord record) async {
    final index = items.indexWhere((item) => item.id == record.id);
    if (index >= 0) items[index] = record;
    return record;
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  AppUser? get currentUser => const AppUser(
        id: 'user-1',
        name: 'João Victor',
        email: 'joao@exemplo.com',
        isEmailConfirmed: true,
      );

  @override
  Stream<AppUser?> get authStateChanges => Stream.value(currentUser);

  @override
  Future<void> signIn({required String email, required String password}) async {}

  @override
  Future<SignUpResult> signUp({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  }) async {
    return const SignUpResult(requiresEmailConfirmation: false);
  }

  @override
  Future<void> signOut() async {}
}

void main() {
  testWidgets('cria e filtra registro de aprendizado na tela', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeLearningRecordRepository();
    final authController = AuthController(_FakeAuthRepository());
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScope(
          controller: authController,
          child: LearningRecordsPage(repository: repo),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(
      find.widgetWithText(TextField, 'Título'),
      'Falha no deploy por variável ausente',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Contexto'),
      'Ambiente de staging quebrou após alterar secrets.',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Lição aprendida'),
      'Validar variáveis obrigatórias antes do deploy.',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Tags separadas por vírgula (opcional)'),
      'ci-cd, deploy',
    );

    await tester.tap(find.text('Salvar aprendizado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Falha no deploy por variável ausente'), findsOneWidget);
    expect(find.text('#ci-cd'), findsWidgets);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar por palavra-chave'),
      'inexistente',
    );
    await tester.pump();

    expect(find.text('Falha no deploy por variável ausente'), findsNothing);
  });
}
