import 'package:supabase_flutter/supabase_flutter.dart';

import '../../actions/domain/action_follow_up.dart';
import '../domain/history_repository.dart';
import '../domain/investigation_history_entry.dart';

class SupabaseHistoryRepository implements HistoryRepository {
  SupabaseHistoryRepository(this._client);

  final SupabaseClient _client;

  static const _selection = '''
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
      probable_cause,
      action,
      responsible,
      due_date,
      expected_result,
      indicator,
      occurrence:occurrences(id,title,project,occurred_on,context,impact),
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

  @override
  Future<List<InvestigationHistoryEntry>> listMine({
    ActionFollowUpStatus? status,
    ActionOutcome? outcome,
  }) async {
    var query = _client.from('action_follow_ups').select(_selection);
    if (status != null) query = query.eq('status', status.value);
    if (outcome != null) query = query.eq('outcome', outcome.value);
    final rows = await query.order('updated_at', ascending: false);
    return (rows as List<dynamic>)
        .map((row) => _fromRow(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
  }

  @override
  Future<InvestigationHistoryEntry?> findById(String followUpId) async {
    final row = await _client
        .from('action_follow_ups')
        .select(_selection)
        .eq('id', followUpId)
        .maybeSingle();
    if (row == null) return null;
    return _fromRow(Map<String, dynamic>.from(row));
  }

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
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }
}
