class ActionRouteArguments {
  const ActionRouteArguments({
    required this.occurrenceId,
    this.investigationId,
    this.methodApplicationId,
  }) : assert(
          investigationId == null || methodApplicationId == null,
          'A ação deve receber apenas uma origem de análise.',
        );

  final String occurrenceId;
  final String? investigationId;
  final String? methodApplicationId;
}
