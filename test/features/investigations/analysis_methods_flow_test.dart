import 'package:agile_knowledge/features/auth/domain/app_user.dart';
import 'package:agile_knowledge/features/auth/domain/auth_repository.dart';
import 'package:agile_knowledge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:agile_knowledge/features/auth/presentation/widgets/auth_scope.dart';
import 'package:agile_knowledge/features/actions/presentation/action_route_arguments.dart';
import 'package:agile_knowledge/app/app_routes.dart';
import 'package:agile_knowledge/features/investigations/domain/analysis_method_catalog.dart';
import 'package:agile_knowledge/features/investigations/domain/method_application.dart';
import 'package:agile_knowledge/features/investigations/domain/method_application_repository.dart';
import 'package:agile_knowledge/features/investigations/domain/method_catalog_repository.dart';
import 'package:agile_knowledge/features/investigations/presentation/pages/analysis_methods_page.dart';
import 'package:agile_knowledge/features/investigations/presentation/pages/guided_analysis_page.dart';
import 'package:agile_knowledge/features/investigations/presentation/pages/method_catalog_admin_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lista somente métodos executáveis e preserva histórico arquivado',
      (tester) async {
    final applicationRepository = _FakeApplicationRepository(
      applications: [
        MethodApplication(
          id: 'application-1',
          occurrenceId: 'occurrence-1',
          methodCode: 'prioritization_matrix',
          status: MethodApplicationStatus.completed,
          answers: const {},
          finalSummary: const {'text': 'A é a prioridade.'},
        ),
      ],
    );
    await _pump(
      tester,
      AnalysisMethodsPage(
        occurrenceId: 'occurrence-1',
        catalogRepository: _FakeCatalogRepository(),
        applicationRepository: applicationRepository,
      ),
    );

    expect(find.text('Diagrama de Ishikawa'), findsOneWidget);
    expect(find.text('Método futuro'), findsNothing);
    expect(find.text('Análises anteriores'), findsOneWidget);
    expect(find.text('Matriz de Priorização'), findsOneWidget);
    expect(find.text('Arquivado'), findsOneWidget);
  });

  testWidgets('valida, conclui PDCA e exibe o resumo final', (tester) async {
    final repository = _FakeApplicationRepository();
    Object? actionArguments;
    await _pump(
      tester,
      GuidedAnalysisPage(
        arguments: GuidedAnalysisArguments(
          occurrenceId: 'occurrence-1',
          method: _method('pdca', 'Ciclo PDCA'),
        ),
        repository: repository,
      ),
      onGenerateRoute: (settings) {
        if (settings.name == AppRoutes.actions) {
          actionArguments = settings.arguments;
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const Scaffold(body: Text('Ação')),
        );
      },
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Planejar checklist');
    await tester.enterText(fields.at(1), 'Aplicar checklist');
    await tester.enterText(fields.at(2), 'Medir falhas');
    await tester.enterText(fields.at(3), 'Padronizar checklist');
    await tester.tap(find.byKey(const Key('completeAnalysis')));
    await tester.pumpAndSettle();

    expect(repository.completedAnswers?['plan'], 'Planejar checklist');
    expect(find.text('Resumo final'), findsOneWidget);
    expect(find.textContaining('Plan: Planejar checklist'), findsOneWidget);
    expect(find.byKey(const Key('actionPlanFromMethod')), findsOneWidget);
    await tester.tap(find.byKey(const Key('actionPlanFromMethod')));
    await tester.pumpAndSettle();

    expect(actionArguments, isA<ActionRouteArguments>());
    final routeArguments = actionArguments! as ActionRouteArguments;
    expect(routeArguments.occurrenceId, 'occurrence-1');
    expect(routeArguments.methodApplicationId, 'application-new');
    expect(routeArguments.investigationId, isNull);
  });

  testWidgets('modo histórico não oferece novo método em ocorrência encerrada',
      (tester) async {
    final repository = _FakeApplicationRepository(
      applications: [
        MethodApplication(
          id: 'application-1',
          occurrenceId: 'occurrence-1',
          methodCode: 'prioritization_matrix',
          status: MethodApplicationStatus.completed,
          answers: const {},
          finalSummary: const {'text': 'A é a prioridade.'},
        ),
      ],
    );
    await _pump(
      tester,
      AnalysisMethodsPage(
        occurrenceId: 'occurrence-1',
        readOnly: true,
        catalogRepository: _FakeCatalogRepository(),
        applicationRepository: repository,
      ),
    );

    expect(find.text('Análises da ocorrência'), findsOneWidget);
    expect(find.text('Diagrama de Ishikawa'), findsNothing);
    expect(find.text('Matriz de Priorização'), findsOneWidget);
    expect(find.text('Aplicar método'), findsNothing);
    expect(find.text('Abrir análise anterior'), findsOneWidget);
  });

  testWidgets('nega administração do catálogo para usuário comum',
      (tester) async {
    await _pump(
      tester,
      MethodCatalogAdminPage(repository: _FakeCatalogRepository()),
    );

    expect(find.text('Acesso restrito a administradores.'), findsOneWidget);
    expect(find.text('Arquivar'), findsNothing);
  });
}

AnalysisMethodCatalogEntry _method(
  String code,
  String title, {
  DateTime? archivedAt,
}) =>
    AnalysisMethodCatalogEntry(
      code: code,
      title: title,
      purpose: 'Finalidade do método.',
      limitations: 'Limitações do método.',
      steps: const ['Etapa 1'],
      archivedAt: archivedAt,
    );

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  RouteFactory? onGenerateRoute,
}) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = AuthController(_FakeAuthRepository());
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      onGenerateRoute: onGenerateRoute,
      home: AuthScope(controller: controller, child: child),
    ),
  );
  await tester.pumpAndSettle();
}

class _FakeCatalogRepository implements MethodCatalogRepository {
  @override
  Future<List<AnalysisMethodCatalogEntry>> listAll() async => [
        _method('ishikawa', 'Diagrama de Ishikawa'),
        _method('future_method', 'Método futuro'),
        _method(
          'prioritization_matrix',
          'Matriz de Priorização',
          archivedAt: DateTime.utc(2026, 12, 1),
        ),
      ];

  @override
  Future<List<AnalysisMethodCatalogEntry>> listActive() async =>
      (await listAll()).where((method) => method.isActive).toList();

  @override
  Future<void> archive(String methodCode) async {}

  @override
  Future<void> restore(String methodCode) async {}
}

class _FakeApplicationRepository implements MethodApplicationRepository {
  _FakeApplicationRepository({this.applications = const []});

  final List<MethodApplication> applications;
  Map<String, dynamic>? completedAnswers;

  @override
  Future<List<MethodApplication>> listForOccurrence(String occurrenceId) async =>
      applications;

  @override
  Future<MethodApplication?> find({
    required String occurrenceId,
    required String methodCode,
  }) async {
    for (final application in applications) {
      if (application.methodCode == methodCode) return application;
    }
    return null;
  }

  @override
  Future<MethodApplication> getOrCreate({
    required String occurrenceId,
    required String methodCode,
  }) async =>
      await find(occurrenceId: occurrenceId, methodCode: methodCode) ??
      MethodApplication(
        id: 'application-new',
        occurrenceId: occurrenceId,
        methodCode: methodCode,
        status: MethodApplicationStatus.draft,
        answers: const {},
      );

  @override
  Future<MethodApplication> saveDraft({
    required String applicationId,
    required Map<String, dynamic> answers,
  }) async =>
      MethodApplication(
        id: applicationId,
        occurrenceId: 'occurrence-1',
        methodCode: 'pdca',
        status: MethodApplicationStatus.draft,
        answers: answers,
      );

  @override
  Future<MethodApplication> complete({
    required String applicationId,
    required Map<String, dynamic> answers,
    required Map<String, dynamic> finalSummary,
  }) async {
    completedAnswers = answers;
    return MethodApplication(
      id: applicationId,
      occurrenceId: 'occurrence-1',
      methodCode: 'pdca',
      status: MethodApplicationStatus.completed,
      answers: answers,
      finalSummary: finalSummary,
    );
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  AppUser? get currentUser => const AppUser(
        id: 'user-1',
        name: 'Pessoa Teste',
        email: 'pessoa@example.com',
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
  }) async =>
      const SignUpResult(requiresEmailConfirmation: false);
}
