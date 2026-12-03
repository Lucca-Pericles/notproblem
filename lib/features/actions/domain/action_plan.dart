enum ActionPlanStatus {
  draft('draft', 'Em revisão'),
  planned('planned', 'Planejada');

  const ActionPlanStatus(this.value, this.label);

  final String value;
  final String label;

  static ActionPlanStatus fromValue(String value) =>
      ActionPlanStatus.values.firstWhere(
        (status) => status.value == value,
        orElse: () => ActionPlanStatus.draft,
      );
}

class ActionPlan {
  const ActionPlan({
    required this.id,
    required this.occurrenceId,
    this.investigationId,
    this.methodApplicationId,
    required this.probableCause,
    required this.action,
    required this.responsible,
    required this.dueDate,
    required this.expectedResult,
    required this.indicator,
    required this.status,
  }) : assert(
          (investigationId == null) != (methodApplicationId == null),
          'Informe exatamente uma origem de análise.',
        );

  final String id;
  final String occurrenceId;
  final String? investigationId;
  final String? methodApplicationId;
  final String probableCause;
  final String action;
  final String responsible;
  final DateTime dueDate;
  final String expectedResult;
  final String indicator;
  final ActionPlanStatus status;

  bool get isFinalized => status == ActionPlanStatus.planned;
}

class NewActionPlan {
  const NewActionPlan({
    required this.occurrenceId,
    this.investigationId,
    this.methodApplicationId,
    required this.probableCause,
    required this.action,
    required this.responsible,
    required this.dueDate,
    required this.expectedResult,
    required this.indicator,
  }) : assert(
          (investigationId == null) != (methodApplicationId == null),
          'Informe exatamente uma origem de análise.',
        );

  final String occurrenceId;
  final String? investigationId;
  final String? methodApplicationId;
  final String probableCause;
  final String action;
  final String responsible;
  final DateTime dueDate;
  final String expectedResult;
  final String indicator;
}
