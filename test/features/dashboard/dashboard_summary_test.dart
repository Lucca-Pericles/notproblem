import 'package:agile_knowledge/features/actions/domain/action_follow_up.dart';
import 'package:agile_knowledge/features/dashboard/domain/dashboard_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'calcula indicadores sem considerar ações canceladas como pendentes',
    () {
      final summary = DashboardSummary.fromActions(
        totalOccurrences: 7,
        actions: const [
          DashboardActionSummary(status: ActionFollowUpStatus.notStarted),
          DashboardActionSummary(status: ActionFollowUpStatus.inProgress),
          DashboardActionSummary(status: ActionFollowUpStatus.cancelled),
          DashboardActionSummary(
            status: ActionFollowUpStatus.completed,
            outcome: ActionOutcome.worked,
          ),
          DashboardActionSummary(
            status: ActionFollowUpStatus.completed,
            outcome: ActionOutcome.partiallyWorked,
          ),
        ],
      );

      expect(summary.totalOccurrences, 7);
      expect(summary.pendingActions, 2);
      expect(summary.completedActions, 2);
      expect(summary.registeredResults, 2);
    },
  );

  test('mantém todos os indicadores zerados quando não há registros', () {
    final summary = DashboardSummary.fromActions(
      totalOccurrences: 0,
      actions: const [],
    );

    expect(summary.totalOccurrences, 0);
    expect(summary.pendingActions, 0);
    expect(summary.completedActions, 0);
    expect(summary.registeredResults, 0);
  });
}
