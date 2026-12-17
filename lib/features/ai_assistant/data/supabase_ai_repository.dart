import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/ai_repository.dart';

class SupabaseAiRepository implements AiRepository {
  const SupabaseAiRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Map<String, String>> suggest(AiRequest request) async {
    try {
      final response = await _client.functions
          .invoke('ai-assistant', body: request.toJson())
          .timeout(const Duration(seconds: 45));
      return parseSuggestion(request.task, response.data);
    } on FunctionException catch (error) {
      final details = error.details;
      if (error.status == 429 &&
          details is Map &&
          details['error'] == 'daily_limit') {
        throw const AiLimitReached();
      }
      rethrow;
    }
  }

  static Map<String, String> parseSuggestion(AiTask task, Object? data) {
    if (data is! Map) throw const FormatException();
    final result = <String, String>{};
    for (final field in task.fields.keys) {
      if (task == AiTask.ishikawa && !data.containsKey(field)) continue;
      final value = data[field];
      if (task == AiTask.ishikawa &&
          value is String &&
          (value.contains(',') || value.length > 240)) {
        throw const FormatException();
      }
      if (value is! String ||
          value.trim().length < 2 ||
          value.length > (field == 'indicator' ? 500 : 4000)) {
        throw const FormatException();
      }
      result[field] = value.trim();
    }
    if (result.isEmpty) throw const FormatException();
    return result;
  }
}
