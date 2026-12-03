import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/learning_record.dart';
import '../domain/learning_record_repository.dart';

class SupabaseLearningRecordRepository implements LearningRecordRepository {
  SupabaseLearningRecordRepository(this._client);

  final SupabaseClient _client;

  static const String _table = 'learning_records';
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool _isUuid(String value) => _uuidPattern.hasMatch(value.trim());

  @override
  Future<List<LearningRecord>> fetchAll() async {
    final response = await _client
        .from(_table)
        .select()
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map(
          (row) => LearningRecord.fromMap(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<LearningRecord?> findById(String id) async {
    final response = await _client
        .from(_table)
        .select()
        .eq('id', id)
        .maybeSingle();

    if (response == null) return null;
    return LearningRecord.fromMap(Map<String, dynamic>.from(response));
  }

  @override
  Future<LearningRecord> create(LearningRecord record) async {
    final payload = _toTablePayload(
      record,
      includeId: _isUuid(record.id),
      includeImmutable: true,
    );
    final response = await _client
        .from(_table)
        .insert(payload)
        .select()
        .single();

    return LearningRecord.fromMap(Map<String, dynamic>.from(response));
  }

  @override
  Future<LearningRecord> update(LearningRecord record) async {
    final payload = _toTablePayload(
      record,
      includeId: false,
      includeImmutable: false,
    );
    final response = await _client
        .from(_table)
        .update(payload)
        .eq('id', record.id)
        .select()
        .single();

    return LearningRecord.fromMap(Map<String, dynamic>.from(response));
  }

  Map<String, dynamic> _toTablePayload(
    LearningRecord record, {
    required bool includeId,
    required bool includeImmutable,
  }) {
    final map = <String, dynamic>{
      'title': record.title,
      'context_summary': record.contextSummary,
      'lesson_learned': record.lessonLearned,
      'method_used': record.methodUsed,
      'action_taken': record.actionTaken,
      'tags': record.tags,
    };

    if (includeImmutable) {
      map.addAll({
        'author_id': record.authorId,
        'created_at': record.createdAt.toUtc().toIso8601String(),
        'occurrence_id': record.occurrenceId,
        'investigation_id': record.investigationId,
        'method_application_id': record.methodApplicationId,
      });
    }
    if (includeId) {
      map['id'] = record.id.trim();
    }

    return map;
  }
}
