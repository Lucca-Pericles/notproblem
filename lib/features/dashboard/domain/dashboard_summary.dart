import '../../actions/domain/action_follow_up.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.totalOccurrences,
    required this.pendingActions,
    required this.completedActions,
    required this.registeredResults,
  });

  static const zero = DashboardSummary(
    totalOccurrences: 0,
    pendingActions: 0,
    completedActions: 0,
    registeredResults: 0,
  );

  factory DashboardSummary.fromActions({
    required int totalOccurrences,
    required Iterable<DashboardActionSummary> actions,
  }) {
    var pendingActions = 0;
    var completedActions = 0;
    var registeredResults = 0;

    for (final action in actions) {
      if (action.status == ActionFollowUpStatus.notStarted ||
          action.status == ActionFollowUpStatus.inProgress) {
        pendingActions++;
      }
      if (action.status == ActionFollowUpStatus.completed) {
        completedActions++;
      }
      if (action.outcome != null) {
        registeredResults++;
      }
    }

    return DashboardSummary(
      totalOccurrences: totalOccurrences,
      pendingActions: pendingActions,
      completedActions: completedActions,
      registeredResults: registeredResults,
    );
  }

  final int totalOccurrences;
  final int pendingActions;
  final int completedActions;
  final int registeredResults;
}

class DashboardActionSummary {
  const DashboardActionSummary({required this.status, this.outcome});

  final ActionFollowUpStatus status;
  final ActionOutcome? outcome;
}
