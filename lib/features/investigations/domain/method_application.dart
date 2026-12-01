enum MethodApplicationStatus {
  draft('draft'),
  completed('completed');

  const MethodApplicationStatus(this.value);
  final String value;

  static MethodApplicationStatus fromValue(String value) =>
      MethodApplicationStatus.values.firstWhere(
        (status) => status.value == value,
        orElse: () => throw ArgumentError.value(value, 'status'),
      );
}

class MethodApplication {
  MethodApplication({
    required this.id,
    required this.occurrenceId,
    required this.methodCode,
    required this.status,
    required Map<String, dynamic> answers,
    Map<String, dynamic>? finalSummary,
  })  : answers = Map.unmodifiable(_copyMap(answers)),
        finalSummary = finalSummary == null
            ? null
            : Map.unmodifiable(_copyMap(finalSummary)) {
    if (id.trim().isEmpty || occurrenceId.trim().isEmpty || methodCode.trim().isEmpty) {
      throw ArgumentError('Identificadores da aplicação são obrigatórios.');
    }
    if (status == MethodApplicationStatus.completed &&
        (this.finalSummary == null || this.finalSummary!.isEmpty)) {
      throw ArgumentError('Uma aplicação concluída exige resumo final.');
    }
  }

  final String id;
  final String occurrenceId;
  final String methodCode;
  final MethodApplicationStatus status;
  final Map<String, dynamic> answers;
  final Map<String, dynamic>? finalSummary;

  bool get isCompleted => status == MethodApplicationStatus.completed;

  static Map<String, dynamic> _copyMap(Map<String, dynamic> source) =>
      source.map((key, value) => MapEntry(key, _copyValue(value)));

  static dynamic _copyValue(dynamic value) => switch (value) {
        Map<String, dynamic>() => Map.unmodifiable(_copyMap(value)),
        List<dynamic>() => List.unmodifiable(value.map(_copyValue)),
        _ => value,
      };
}
