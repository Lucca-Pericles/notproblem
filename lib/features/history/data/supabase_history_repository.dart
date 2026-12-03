import 'package:supabase_flutter/supabase_flutter.dart';

import '../../actions/domain/action_follow_up.dart';
import '../../investigations/domain/analysis_method_catalog.dart';
import '../../occurrences/domain/occurrence.dart';
import '../domain/history_repository.dart';
import '../domain/investigation_history_entry.dart';

class SupabaseHistoryRepository implements HistoryRepository {
  SupabaseHistoryRepository(this._client);

  final SupabaseClient _client;

  static const _followUpSelection = '''
    id,
    status,
    observed_result,
    outcome,
    updated_at,
    notes:action_follow_up_notes(id,note,created_at),
    learning:learning_records!learning_records_follow_up_owner_fkey(
      lesson_learned,
      created_at
    ),
    plan:action_plans!action_follow_ups_plan_owner_fkey(
      id,
      status,
      probable_cause,
      action,
      responsible,
      due_date,
      expected_result,
      indicator,
      occurrence:occurrences(id,title,project,occurred_on,context,impact,status),
      investigation:five_why_investigations!action_plans_investigation_occurrence_fkey(
        id,answer_1,answer_2,answer_3,answer_4,answer_5
      ),
      method_application:method_applications!action_plans_method_application_occurrence_fkey(
        id,
        final_summary,
        method:analysis_methods!method_applications_method_code_fkey(title)
      )
    )
  ''';

  static const _occurrenceSelection = '''
    id,title,project,occurred_on,context,impact,status,
    investigations:five_why_investigations(
      id,status,answer_1,answer_2,answer_3,answer_4,answer_5
    ),
    applications:method_applications(
      id,status,final_summary,
      method:analysis_methods!method_applications_method_code_fkey(
        code,title,purpose,limitations,steps,archived_at
      )
    ),
    plans:action_plans!action_plans_occurrence_id_fkey(
      id,status,
      probable_cause,action,responsible,due_date,expected_result,indicator,
      investigation_id,method_application_id,
      follow_ups:action_follow_ups!action_follow_ups_plan_owner_fkey(
        id,status,observed_result,outcome,updated_at,
        notes:action_follow_up_notes(id,note,created_at),
        learning:learning_records!learning_records_follow_up_owner_fkey(
          lesson_learned,created_at
        )
      )
    )
  ''';

  @override
  Future<List<InvestigationHistoryEntry>> listMine({
    OccurrenceStatus? stage,
    ActionOutcome? outcome,
  }) async {
    var query = _client.from('occurrences').select(_occurrenceSelection);
    if (stage != null) query = query.eq('status', stage.value);
    final rows = await query.order('occurred_on', ascending: false);
    final entries = <InvestigationHistoryEntry>[
      for (final row in rows as List<dynamic>)
        ..._fromOccurrence(Map<String, dynamic>.from(row as Map)),
    ];
    if (outcome != null) {
      entries.removeWhere((entry) => entry.outcome != outcome);
    }
    return List.unmodifiable(entries);
  }

  @override
  Future<InvestigationHistoryEntry?> findById(String followUpId) async {
    final row = await _client
        .from('action_follow_ups')
        .select(_followUpSelection)
        .eq('id', followUpId)
        .maybeSingle();
    if (row == null) return null;
    return _fromRow(Map<String, dynamic>.from(row));
  }

  List<InvestigationHistoryEntry> _fromOccurrence(
    Map<String, dynamic> occurrence,
  ) {
    final stage = OccurrenceStatus.fromValue(occurrence['status'] as String);
    final investigations = _relatedList(occurrence['investigations']);
    final applications = _relatedList(occurrence['applications']);
    final plans = _relatedList(occurrence['plans']);
    final entries = <InvestigationHistoryEntry>[];

    for (final plan in plans) {
      final followUps = _relatedList(plan['follow_ups']);
      if (followUps.isNotEmpty) {
        for (final followUp in followUps) {
          entries.add(_fromOccurrenceCycle(
            occurrence: occurrence,
            stage: stage,
            plan: plan,
            followUp: followUp,
            investigations: investigations,
            applications: applications,
          ));
        }
      } else {
        entries.add(_partialFromPlan(
          occurrence,
          stage,
          plan,
          investigations,
          applications,
        ));
      }
    }
    if (plans.isNotEmpty) return entries;

    for (final investigation in investigations) {
      entries.add(_partialFromFiveWhys(occurrence, stage, investigation));
    }
    for (final application in applications) {
      entries.add(_partialFromApplication(occurrence, stage, application));
    }
    if (entries.isEmpty) {
      entries.add(_partialBase(occurrence, stage));
    }
    return entries;
  }

  InvestigationHistoryEntry _partialBase(
    Map<String, dynamic> occurrence,
    OccurrenceStatus stage,
  ) => InvestigationHistoryEntry.partial(
        id: occurrence['id'] as String,
        occurrenceId: occurrence['id'] as String,
        occurrenceTitle: occurrence['title'] as String,
        project: occurrence['project'] as String,
        occurredOn: DateTime.parse(occurrence['occurred_on'] as String),
        context: occurrence['context'] as String,
        impact: occurrence['impact'] as String,
        stage: stage,
        methodUsed: 'Escolher método de análise',
      );

  InvestigationHistoryEntry _partialFromFiveWhys(
    Map<String, dynamic> occurrence,
    OccurrenceStatus stage,
    Map<String, dynamic> investigation, {
    String? actionPlanId,
    String? actionPlanStatus,
  }) => InvestigationHistoryEntry.partial(
        id: investigation['id'] as String,
        occurrenceId: occurrence['id'] as String,
        occurrenceTitle: occurrence['title'] as String,
        project: occurrence['project'] as String,
        occurredOn: DateTime.parse(occurrence['occurred_on'] as String),
        context: occurrence['context'] as String,
        impact: occurrence['impact'] as String,
        stage: stage,
        investigationId: investigation['id'] as String,
        actionPlanId: actionPlanId,
        actionPlanStatus: actionPlanStatus,
        methodUsed: '5 Porquês',
        fiveWhys: _draftAnswers(investigation),
      );

  InvestigationHistoryEntry _partialFromApplication(
    Map<String, dynamic> occurrence,
    OccurrenceStatus stage,
    Map<String, dynamic> application, {
    String? actionPlanId,
    String? actionPlanStatus,
  }) {
    final method = _methodFrom(application);
    return InvestigationHistoryEntry.partial(
      id: application['id'] as String,
      occurrenceId: occurrence['id'] as String,
      occurrenceTitle: occurrence['title'] as String,
      project: occurrence['project'] as String,
      occurredOn: DateTime.parse(occurrence['occurred_on'] as String),
      context: occurrence['context'] as String,
      impact: occurrence['impact'] as String,
      stage: stage,
      methodApplicationId: application['id'] as String,
      actionPlanId: actionPlanId,
      actionPlanStatus: actionPlanStatus,
      methodUsed: method.title,
      analysisMethod: method,
      analysisSummary: _summary(application['final_summary']),
    );
  }

  InvestigationHistoryEntry _partialFromPlan(
    Map<String, dynamic> occurrence,
    OccurrenceStatus stage,
    Map<String, dynamic> plan,
    List<Map<String, dynamic>> investigations,
    List<Map<String, dynamic>> applications,
  ) {
    final investigationId = plan['investigation_id'] as String?;
    final applicationId = plan['method_application_id'] as String?;
    if (applicationId != null) {
      return _partialFromApplication(
        occurrence,
        stage,
        applications.firstWhere((item) => item['id'] == applicationId),
        actionPlanId: plan['id'] as String,
        actionPlanStatus: plan['status'] as String,
      );
    }
    return _partialFromFiveWhys(
      occurrence,
      stage,
      investigations.firstWhere((item) => item['id'] == investigationId),
      actionPlanId: plan['id'] as String,
      actionPlanStatus: plan['status'] as String,
    );
  }

  InvestigationHistoryEntry _fromOccurrenceCycle({
    required Map<String, dynamic> occurrence,
    required OccurrenceStatus stage,
    required Map<String, dynamic> plan,
    required Map<String, dynamic> followUp,
    required List<Map<String, dynamic>> investigations,
    required List<Map<String, dynamic>> applications,
  }) {
    final investigationId = plan['investigation_id'] as String?;
    final applicationId = plan['method_application_id'] as String?;
    final investigation = investigationId == null
        ? null
        : investigations.firstWhere((item) => item['id'] == investigationId);
    final application = applicationId == null
        ? null
        : applications.firstWhere((item) => item['id'] == applicationId);
    final method = application == null ? null : _methodFrom(application);
    final learning = _relatedMap(followUp['learning'], isRequired: false);
    return InvestigationHistoryEntry(
      followUpId: followUp['id'] as String,
      occurrenceId: occurrence['id'] as String,
      occurrenceTitle: occurrence['title'] as String,
      project: occurrence['project'] as String,
      occurredOn: DateTime.parse(occurrence['occurred_on'] as String),
      context: occurrence['context'] as String,
      impact: occurrence['impact'] as String,
      investigationId: investigationId,
      methodApplicationId: applicationId,
      actionPlanId: plan['id'] as String,
      actionPlanStatus: plan['status'] as String,
      methodUsed: method?.title ?? '5 Porquês',
      analysisMethod: method,
      analysisSummary: application == null
          ? null
          : _summary(application['final_summary']),
      fiveWhys: [
        for (var index = 1; index <= 5; index++)
          (investigation?['answer_$index'] as String?) ?? '',
      ],
      probableCause: plan['probable_cause'] as String,
      action: plan['action'] as String,
      responsible: plan['responsible'] as String,
      dueDate: DateTime.parse(plan['due_date'] as String),
      expectedResult: plan['expected_result'] as String,
      indicator: plan['indicator'] as String,
      status: ActionFollowUpStatus.fromValue(followUp['status'] as String),
      observedResult: followUp['observed_result'] as String?,
      outcome: ActionOutcome.fromValue(followUp['outcome'] as String?),
      evaluatedAt: DateTime.parse(followUp['updated_at'] as String),
      notes: _notes(followUp['notes']),
      lessonLearned: learning?['lesson_learned'] as String?,
      learningRecordedAt: learning == null
          ? null
          : DateTime.parse(learning['created_at'] as String),
      stage: stage,
    );
  }

  AnalysisMethodCatalogEntry _methodFrom(Map<String, dynamic> application) {
    final row = _relatedMap(application['method'])!;
    return AnalysisMethodCatalogEntry(
      code: row['code'] as String,
      title: row['title'] as String,
      purpose: row['purpose'] as String,
      limitations: row['limitations'] as String,
      steps: (row['steps'] as List<dynamic>).cast<String>(),
      archivedAt: row['archived_at'] == null
          ? null
          : DateTime.parse(row['archived_at'] as String),
    );
  }

  String? _summary(dynamic raw) => raw is Map
      ? Map<String, dynamic>.from(raw)['text'] as String?
      : null;

  List<InvestigationHistoryNote> _notes(dynamic raw) {
    final notes = _relatedList(raw)
        .map((note) => InvestigationHistoryNote(
              note: note['note'] as String,
              createdAt: DateTime.parse(note['created_at'] as String),
            ))
        .toList();
    notes.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return notes;
  }

  List<String> _draftAnswers(Map<String, dynamic> investigation) => [
        for (var index = 1; index <= 5; index++)
          investigation['answer_$index'],
      ].whereType<String>().toList(growable: false);

  InvestigationHistoryEntry _fromRow(Map<String, dynamic> row) {
    final plan = _relatedMap(row['plan'])!;
    final occurrence = _relatedMap(plan['occurrence'])!;
    final investigation =
        _relatedMap(plan['investigation'], isRequired: false);
    final methodApplication =
        _relatedMap(plan['method_application'], isRequired: false);
    if (investigation == null && methodApplication == null) {
      throw const FormatException('Ciclo da investigação sem origem.');
    }
    final method = methodApplication == null
        ? null
        : _relatedMap(methodApplication['method'], isRequired: false);
    final rawSummary = methodApplication?['final_summary'];
    final summary = rawSummary is Map
        ? Map<String, dynamic>.from(rawSummary)['text'] as String?
        : null;
    final learning = _relatedMap(row['learning'], isRequired: false);
    final notes = _relatedList(row['notes'])
        .map(
          (note) => InvestigationHistoryNote(
            note: note['note'] as String,
            createdAt: DateTime.parse(note['created_at'] as String),
          ),
        )
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    return InvestigationHistoryEntry(
      followUpId: row['id'] as String,
      occurrenceId: occurrence['id'] as String,
      occurrenceTitle: occurrence['title'] as String,
      project: occurrence['project'] as String,
      occurredOn: DateTime.parse(occurrence['occurred_on'] as String),
      context: occurrence['context'] as String,
      impact: occurrence['impact'] as String,
      investigationId: investigation?['id'] as String?,
      methodApplicationId: methodApplication?['id'] as String?,
      actionPlanId: plan['id'] as String,
      actionPlanStatus: plan['status'] as String,
      methodUsed: method?['title'] as String? ?? '5 Porquês',
      analysisSummary: summary,
      fiveWhys: [
        for (var index = 1; index <= 5; index++)
          (investigation?['answer_$index'] as String?) ?? '',
      ],
      probableCause: plan['probable_cause'] as String,
      action: plan['action'] as String,
      responsible: plan['responsible'] as String,
      dueDate: DateTime.parse(plan['due_date'] as String),
      expectedResult: plan['expected_result'] as String,
      indicator: plan['indicator'] as String,
      status: ActionFollowUpStatus.fromValue(row['status'] as String),
      observedResult: row['observed_result'] as String?,
      outcome: ActionOutcome.fromValue(row['outcome'] as String?),
      evaluatedAt: DateTime.parse(row['updated_at'] as String),
      notes: notes,
      lessonLearned: learning?['lesson_learned'] as String?,
      learningRecordedAt: learning == null
          ? null
          : DateTime.parse(learning['created_at'] as String),
      stage: OccurrenceStatus.fromValue(occurrence['status'] as String),
    );
  }

  Map<String, dynamic>? _relatedMap(
    dynamic value, {
    bool isRequired = true,
  }) {
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is List && value.isNotEmpty && value.first is Map) {
      return Map<String, dynamic>.from(value.first as Map);
    }
    if (!isRequired) return null;
    throw const FormatException('Ciclo da investigação incompleto.');
  }

  List<Map<String, dynamic>> _relatedList(dynamic value) {
    if (value is Map) {
      return [Map<String, dynamic>.from(value)];
    }
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }
}