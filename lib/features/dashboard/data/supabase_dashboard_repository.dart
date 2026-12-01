import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/dashboard_repository.dart';
import '../domain/dashboard_summary.dart';

class SupabaseDashboardRepository implements DashboardRepository {
  SupabaseDashboardRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<DashboardSummary> loadMine() async {
    final counts = await Future.wait<int>([
      _client.from('occurrences').count(),
      _client.from('action_follow_ups').count().inFilter(
        'status',
        ['not_started', 'in_progress'],
      ),
      _client
          .from('action_follow_ups')
          .count()
          .eq('status', 'completed'),
      _client
          .from('action_follow_ups')
          .count()
          .not('outcome', 'is', null),
    ]);

    return DashboardSummary(
      totalOccurrences: counts[0],
      pendingActions: counts[1],
      completedActions: counts[2],
      registeredResults: counts[3],
    );
  }
}
