import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/method_application.dart';
import '../domain/method_application_repository.dart';

class SupabaseMethodApplicationRepository
    implements MethodApplicationRepository {
  SupabaseMethodApplicationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<MethodApplication>> listForOccurrence(
    String occurrenceId,
  ) async {
    final rows = await _client
        .from('method_applications')
        .select()
        .eq('occurrence_id', occurrenceId)
        .order('created_at');
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<MethodApplication?> find({
    required String occurrenceId,
    required String methodCode,
  }) async {
    final row = await _client
        .from('method_applications')
        .select()
        .eq('occurrence_id', occurrenceId)
        .eq('method_code', methodCode)
        .maybeSingle();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<MethodApplication> getOrCreate({
    required String occurrenceId,
    required String methodCode,
  }) async {
    final existing = await find(
      occurrenceId: occurrenceId,
      methodCode: methodCode,
    );
    if (existing != null) return existing;

    try {
      final row = await _client
          .from('method_applications')
          .insert({
            'occurrence_id': occurrenceId,
            'method_code': methodCode,
          })
          .select()
          .single();
      return _fromRow(row);
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow;
      final concurrent = await find(
        occurrenceId: occurrenceId,
        methodCode: methodCode,
      );
      if (concurrent == null) rethrow;
      return concurrent;
    }
  }

  @override
  Future<MethodApplication> saveDraft({
    required String applicationId,
    required Map<String, dynamic> answers,
  }) =>
      _update(applicationId, {'answers': answers});

  @override
  Future<MethodApplication> complete({
    required String applicationId,
    required Map<String, dynamic> answers,
    required Map<String, dynamic> finalSummary,
  }) async {
    final row = await _client.rpc(
      'complete_method_application',
      params: {
        'application_id': applicationId,
        'application_answers': answers,
        'application_summary': finalSummary,
      },
    ).single();
    return _fromRow(row);
  }

  Future<MethodApplication> _update(
    String applicationId,
    Map<String, dynamic> values,
  ) async {
    final row = await _client
        .from('method_applications')
        .update(values)
        .eq('id', applicationId)
        .select()
        .maybeSingle();
    if (row == null) {
      throw StateError('A aplicação do método não pode ser atualizada.');
    }
    return _fromRow(row);
  }

  MethodApplication _fromRow(Map<String, dynamic> row) => MethodApplication(
        id: row['id'] as String,
        occurrenceId: row['occurrence_id'] as String,
        methodCode: row['method_code'] as String,
        status: MethodApplicationStatus.fromValue(row['status'] as String),
        answers: Map<String, dynamic>.from(row['answers'] as Map),
        finalSummary: row['final_summary'] == null
            ? null
            : Map<String, dynamic>.from(row['final_summary'] as Map),
      );
}
