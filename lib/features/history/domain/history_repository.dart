import '../../actions/domain/action_follow_up.dart';
import 'investigation_history_entry.dart';

abstract interface class HistoryRepository {
  Future<List<InvestigationHistoryEntry>> listMine({
    ActionFollowUpStatus? status,
    ActionOutcome? outcome,
  });

  Future<InvestigationHistoryEntry?> findById(String followUpId);
}
