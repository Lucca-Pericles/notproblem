import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../features/actions/data/supabase_action_plan_repository.dart';
import '../features/actions/data/supabase_action_follow_up_repository.dart';
import '../features/actions/domain/action_follow_up_repository.dart';
import '../features/actions/domain/action_plan_repository.dart';
import '../features/actions/presentation/pages/action_follow_up_page.dart';
import '../features/actions/presentation/action_route_arguments.dart';
import '../features/ai_assistant/data/supabase_ai_repository.dart';
import '../features/ai_assistant/domain/ai_repository.dart';
import '../features/auth/data/supabase_auth_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/presentation/controllers/auth_controller.dart';
import '../features/auth/presentation/pages/auth_configuration_page.dart';
import '../features/auth/presentation/pages/email_confirmed_page.dart';
import '../features/auth/presentation/pages/sign_in_page.dart';
import '../features/auth/presentation/pages/sign_up_page.dart';
import '../features/auth/presentation/widgets/auth_scope.dart';
import '../features/dashboard/data/supabase_dashboard_repository.dart';
import '../features/dashboard/domain/dashboard_repository.dart';
import '../features/dashboard/presentation/pages/dashboard_page.dart';
import '../features/history/data/supabase_history_repository.dart';
import '../features/history/domain/history_repository.dart';
import '../features/history/presentation/pages/history_detail_page.dart';
import '../features/history/presentation/pages/history_page.dart';
import '../features/investigations/data/supabase_five_whys_repository.dart';
import '../features/investigations/data/supabase_method_application_repository.dart';
import '../features/investigations/data/supabase_method_catalog_repository.dart';
import '../features/investigations/domain/five_whys_repository.dart';
import '../features/investigations/domain/analysis_method_catalog.dart';
import '../features/investigations/domain/method_application_repository.dart';
import '../features/investigations/domain/method_catalog_repository.dart';
import '../features/investigations/presentation/pages/analysis_methods_page.dart';
import '../features/investigations/presentation/pages/guided_analysis_page.dart';
import '../features/investigations/presentation/pages/investigation_page.dart';
import '../features/investigations/presentation/pages/investigation_review_page.dart';
import '../features/investigations/presentation/pages/method_catalog_admin_page.dart';
import '../features/learning_records/data/supabase_learning_record_repository.dart';
import '../features/learning_records/domain/learning_record_repository.dart';
import '../features/learning_records/presentation/pages/learning_records_page.dart';
import '../features/occurrences/presentation/pages/new_occurrence_page.dart';
import '../features/occurrences/presentation/pages/occurrence_detail_page.dart';
import '../features/occurrences/presentation/pages/occurrences_page.dart';
import '../features/occurrences/data/supabase_occurrence_repository.dart';
import '../features/occurrences/domain/occurrence_repository.dart';
import 'app_routes.dart';

class AgileKnowledgeApp extends StatefulWidget {
  const AgileKnowledgeApp({
    this.aiRepository,
    this.authRepository,
    this.occurrenceRepository,
    this.fiveWhysRepository,
    this.methodCatalogRepository,
    this.methodApplicationRepository,
    this.actionPlanRepository,
    this.actionFollowUpRepository,
    this.learningRecordRepository,
    this.historyRepository,
    this.dashboardRepository,
    this.showEmailConfirmationNotification,
    super.key,
  });

  final AiRepository? aiRepository;
  final AuthRepository? authRepository;
  final OccurrenceRepository? occurrenceRepository;
  final FiveWhysRepository? fiveWhysRepository;
  final MethodCatalogRepository? methodCatalogRepository;
  final MethodApplicationRepository? methodApplicationRepository;
  final ActionPlanRepository? actionPlanRepository;
  final ActionFollowUpRepository? actionFollowUpRepository;
  final LearningRecordRepository? learningRecordRepository;
  final HistoryRepository? historyRepository;
  final DashboardRepository? dashboardRepository;
  final bool? showEmailConfirmationNotification;

  @override
  State<AgileKnowledgeApp> createState() => _AgileKnowledgeAppState();
}

class _AgileKnowledgeAppState extends State<AgileKnowledgeApp> {
  AuthController? _authController;
  AiRepository? _aiRepository;
  OccurrenceRepository? _occurrenceRepository;
  FiveWhysRepository? _fiveWhysRepository;
  MethodCatalogRepository? _methodCatalogRepository;
  MethodApplicationRepository? _methodApplicationRepository;
  ActionPlanRepository? _actionPlanRepository;
  ActionFollowUpRepository? _actionFollowUpRepository;
  LearningRecordRepository? _learningRecordRepository;
  HistoryRepository? _historyRepository;
  DashboardRepository? _dashboardRepository;

  @override
  void initState() {
    super.initState();

    _aiRepository = widget.aiRepository;
    final repository = widget.authRepository;
    if (repository != null) {
      _authController = AuthController(repository);
      _occurrenceRepository = widget.occurrenceRepository;
      _fiveWhysRepository = widget.fiveWhysRepository;
      _methodCatalogRepository = widget.methodCatalogRepository;
      _methodApplicationRepository = widget.methodApplicationRepository;
      _actionPlanRepository = widget.actionPlanRepository;
      _actionFollowUpRepository = widget.actionFollowUpRepository;
      _learningRecordRepository = widget.learningRecordRepository;
      _historyRepository = widget.historyRepository;
      _dashboardRepository = widget.dashboardRepository;
    } else if (AppConfig.hasSupabaseCredentials) {
      if (AppConfig.aiEnabled) {
        _aiRepository ??= SupabaseAiRepository(Supabase.instance.client);
      }
      _authController = AuthController(
        SupabaseAuthRepository(Supabase.instance.client),
        emailConfirmationRedirectUrl: AppConfig.emailConfirmationRedirectUrl,
      );
      _occurrenceRepository = SupabaseOccurrenceRepository(
        Supabase.instance.client,
      );
      _fiveWhysRepository = SupabaseFiveWhysRepository(
        Supabase.instance.client,
      );
      _methodCatalogRepository = SupabaseMethodCatalogRepository(
        Supabase.instance.client,
      );
      _methodApplicationRepository = SupabaseMethodApplicationRepository(
        Supabase.instance.client,
      );
      _actionPlanRepository = SupabaseActionPlanRepository(
        Supabase.instance.client,
      );
      _actionFollowUpRepository = SupabaseActionFollowUpRepository(
        Supabase.instance.client,
      );
      _learningRecordRepository = SupabaseLearningRecordRepository(
        Supabase.instance.client,
      );
      _historyRepository = SupabaseHistoryRepository(
        Supabase.instance.client,
      );
      _dashboardRepository = SupabaseDashboardRepository(
        Supabase.instance.client,
      );
    }
  }

  @override
  void dispose() {
    _authController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _authController;

    return MaterialApp(
      title: 'Agile Knowledge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: controller == null
          ? const AuthConfigurationPage()
          : AuthScope(
              controller: controller,
              child: _EmailConfirmationNotice(
                controller: controller,
                show: widget.showEmailConfirmationNotification ??
                    AppConfig.isEmailConfirmationCallback,
                child: _AuthGate(
                  controller: controller,
                  dashboardRepository: _dashboardRepository,
                ),
              ),
            ),
      onGenerateRoute: controller == null
          ? null
          : (settings) => _buildRoute(settings, controller),
    );
  }

  Route<void> _buildRoute(
    RouteSettings settings,
    AuthController controller,
  ) {
    final publicPage = switch (settings.name) {
      AppRoutes.signIn => SignInPage(controller: controller),
      AppRoutes.signUp => SignUpPage(controller: controller),
      AppRoutes.emailConfirmed => EmailConfirmedPage(controller: controller),
      _ => null,
    };

    if (publicPage != null) {
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => AuthScope(controller: controller, child: publicPage),
      );
    }

    final guidedArguments = settings.arguments is GuidedAnalysisArguments
        ? settings.arguments! as GuidedAnalysisArguments
        : GuidedAnalysisArguments(
            occurrenceId: '',
            method: AnalysisMethodCatalogEntry(
              code: 'invalid',
              title: 'Método indisponível',
              purpose: 'Método indisponível.',
              limitations: 'Volte e selecione um método ativo.',
              steps: const ['Selecionar método'],
            ),
          );
    final methodsArguments = settings.arguments is AnalysisMethodsArguments
        ? settings.arguments! as AnalysisMethodsArguments
        : AnalysisMethodsArguments(
            occurrenceId: settings.arguments is String
                ? settings.arguments! as String
                : '',
          );
    final investigationOccurrenceId =
        settings.arguments is String ? settings.arguments! as String : '';
    final actionArguments = settings.arguments is ActionRouteArguments
        ? settings.arguments! as ActionRouteArguments
        : ActionRouteArguments(
            occurrenceId: settings.arguments is String
                ? settings.arguments! as String
                : '',
          );

    final privatePage = switch (settings.name) {
      AppRoutes.dashboard => DashboardPage(repository: _dashboardRepository),
      AppRoutes.occurrences =>
        OccurrencesPage(repository: _occurrenceRepository),
      AppRoutes.newOccurrence => NewOccurrencePage(
          repository: _occurrenceRepository,
        ),
      AppRoutes.occurrenceDetail => OccurrenceDetailPage(
          occurrenceId: settings.arguments as String? ?? '',
          repository: _occurrenceRepository,
          fiveWhysRepository: _fiveWhysRepository,
          methodApplicationRepository: _methodApplicationRepository,
        ),
      AppRoutes.investigations => investigationOccurrenceId.isEmpty
          ? AnalysisMethodsPage(
              occurrenceId: '',
              catalogRepository: _methodCatalogRepository,
              applicationRepository: _methodApplicationRepository,
            )
          : InvestigationPage(
              aiRepository: _aiRepository,
              occurrenceId: investigationOccurrenceId,
              occurrenceRepository: _occurrenceRepository,
              fiveWhysRepository: _fiveWhysRepository,
            ),
      AppRoutes.analysisMethods => AnalysisMethodsPage(
          aiRepository: _aiRepository,
          occurrenceId: methodsArguments.occurrenceId,
          readOnly: methodsArguments.readOnly,
          catalogRepository: _methodCatalogRepository,
          applicationRepository: _methodApplicationRepository,
        ),
      AppRoutes.guidedAnalysis => GuidedAnalysisPage(
          aiRepository: _aiRepository,
          arguments: guidedArguments,
          repository: _methodApplicationRepository,
        ),
      AppRoutes.methodCatalogAdmin => MethodCatalogAdminPage(
          repository: _methodCatalogRepository,
        ),
      AppRoutes.investigationReview => InvestigationReviewPage(
          aiRepository: _aiRepository,
          occurrenceId: settings.arguments as String? ?? '',
          occurrenceRepository: _occurrenceRepository,
          fiveWhysRepository: _fiveWhysRepository,
          methodApplicationRepository: _methodApplicationRepository,
          actionPlanRepository: _actionPlanRepository,
        ),
      AppRoutes.actions => ActionFollowUpPage(
          aiRepository: _aiRepository,
          occurrenceId: actionArguments.occurrenceId,
          investigationId: actionArguments.investigationId,
          methodApplicationId: actionArguments.methodApplicationId,
          occurrenceRepository: _occurrenceRepository,
          fiveWhysRepository: _fiveWhysRepository,
          methodApplicationRepository: _methodApplicationRepository,
          actionPlanRepository: _actionPlanRepository,
          actionFollowUpRepository: _actionFollowUpRepository,
        ),
      AppRoutes.learningRecords => LearningRecordsPage(
          repository: _learningRecordRepository,
        ),
      AppRoutes.history => HistoryPage(repository: _historyRepository),
      AppRoutes.historyDetail => HistoryDetailPage(
          followUpId: settings.arguments as String? ?? '',
          repository: _historyRepository,
        ),
      _ => DashboardPage(repository: _dashboardRepository),
    };

    return MaterialPageRoute(
      settings: settings,
      builder: (_) => AuthScope(
        controller: controller,
        child: _PrivateRoute(
          controller: controller,
          child: privatePage,
        ),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate({
    required this.controller,
    required this.dashboardRepository,
  });

  final AuthController controller;
  final DashboardRepository? dashboardRepository;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (controller.isLoadingSession) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!controller.isAuthenticated) {
          return SignInPage(controller: controller);
        }

        return DashboardPage(repository: dashboardRepository);
      },
    );
  }
}

class _EmailConfirmationNotice extends StatefulWidget {
  const _EmailConfirmationNotice({
    required this.controller,
    required this.show,
    required this.child,
  });

  final AuthController controller;
  final bool show;
  final Widget child;

  @override
  State<_EmailConfirmationNotice> createState() =>
      _EmailConfirmationNoticeState();
}

class _EmailConfirmationNoticeState extends State<_EmailConfirmationNotice> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_showWhenAuthenticated);
    _showWhenAuthenticated();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_showWhenAuthenticated);
    super.dispose();
  }

  void _showWhenAuthenticated() {
    if (_shown || !widget.show || !widget.controller.isAuthenticated) return;
    _shown = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'E-mail confirmado com sucesso. Você já pode usar o sistema.',
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _PrivateRoute extends StatelessWidget {
  const _PrivateRoute({required this.controller, required this.child});

  final AuthController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (!controller.isAuthenticated) {
          return SignInPage(controller: controller);
        }

        return child;
      },
    );
  }
}
