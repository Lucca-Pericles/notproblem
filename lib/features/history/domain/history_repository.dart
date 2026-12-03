import '../../actions/domain/action_follow_up.dart';
import '../../occurrences/domain/occurrence.dart';
import 'investigation_history_entry.dart';

abstract interface class HistoryRepository {
  Future<List<InvestigationHistoryEntry>> listMine({
    OccurrenceStatus? stage,
    ActionOutcome? outcome,
  });

  Future<InvestigationHistoryEntry?> findById(String followUpId);
}