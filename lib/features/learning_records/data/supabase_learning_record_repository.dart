import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/learning_record.dart';
import '../domain/learning_record_repository.dart';

class SupabaseLearningRecordRepository implements LearningRecordRepository {
  SupabaseLearningRecordRepository(this._client);

  final SupabaseClient _client;

  static const String _table = 'learning_records';

  @override
  Future<List<LearningRecord>> fetchAll() async {
    final response = await _client
        .from(_table)
        .select()
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((row) => LearningRecord.fromMap(Map<String, dynamic>.from(row as Map)))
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
    final response = await _client
        .from(_table)
        .insert(record.toMap())
        .select()
        .single();

    return LearningRecord.fromMap(Map<String, dynamic>.from(response));
  }

  @override
  Future<LearningRecord> update(LearningRecord record) async {
    final payload = record.toMap()..remove('id');
    final response = await _client
        .from(_table)
        .update(payload)
        .eq('id', record.id)
        .select()
        .single();

    return LearningRecord.fromMap(Map<String, dynamic>.from(response));
  }
}
