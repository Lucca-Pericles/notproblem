import 'dart:async';

import 'package:agile_knowledge/features/auth/domain/app_user.dart';
import 'package:agile_knowledge/features/auth/domain/auth_repository.dart';
import 'package:agile_knowledge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:agile_knowledge/features/auth/presentation/widgets/auth_scope.dart';
import 'package:agile_knowledge/features/dashboard/domain/dashboard_repository.dart';
import 'package:agile_knowledge/features/dashboard/domain/dashboard_summary.dart';
import 'package:agile_knowledge/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exibe loading e os quatro indicadores do usuário', (
    tester,
  ) async {
    final completer = Completer<DashboardSummary>();
    final repository = _FakeDashboardRepository(loader: () => completer.future);
    await _pumpDashboard(tester, repository);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(
      const DashboardSummary(
        totalOccurrences: 8,
        pendingActions: 3,
        completedActions: 4,
        registeredResults: 2,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ocorrências'), findsWidgets);
    expect(find.text('Ações pendentes'), findsOneWidget);
    expect(find.text('Ações concluídas'), findsOneWidget);
    expect(find.text('Resultados registrados'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Investigações recentes'), findsNothing);
  });

  testWidgets('permite tentar novamente após erro', (tester) async {
    var attempts = 0;
    final repository = _FakeDashboardRepository(
      loader: () async {
        attempts++;
        if (attempts == 1) throw StateError('falha');
        return DashboardSummary.zero;
      },
    );
    await _pumpDashboard(tester, repository);
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar o resumo.'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Não foi possível carregar o resumo.'), findsNothing);
    expect(find.text('0'), findsNWidgets(4));
  });

  for (final size in <Size>[const Size(1440, 900), const Size(390, 844)]) {
    testWidgets('funciona sem overflow em ${size.width.toInt()}px', (
      tester,
    ) async {
      final repository = _FakeDashboardRepository(
        loader: () async => const DashboardSummary(
          totalOccurrences: 1,
          pendingActions: 2,
          completedActions: 3,
          registeredResults: 4,
        ),
      );
      await _pumpDashboard(tester, repository, size: size);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Ocorrências'), findsWidgets);
      expect(find.text('Resultados registrados'), findsOneWidget);
    });
  }
}

class _FakeDashboardRepository implements DashboardRepository {
  _FakeDashboardRepository({required this.loader});

  final Future<DashboardSummary> Function() loader;

  @override
  Future<DashboardSummary> loadMine() => loader();
}

Future<void> _pumpDashboard(
  WidgetTester tester,
  DashboardRepository repository, {
  Size size = const Size(1200, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final controller = AuthController(_AuthenticatedRepository());
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: AuthScope(
        controller: controller,
        child: DashboardPage(repository: repository),
      ),
    ),
  );
  await tester.pump();
}

class _AuthenticatedRepository implements AuthRepository {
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
