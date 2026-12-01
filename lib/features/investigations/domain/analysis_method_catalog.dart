class AnalysisMethodCatalogEntry {
  AnalysisMethodCatalogEntry({
    required String code,
    required String title,
    required String purpose,
    required String limitations,
    required List<String> steps,
    this.archivedAt,
  })  : code = _required(code, 'code'),
        title = _required(title, 'title'),
        purpose = _required(purpose, 'purpose'),
        limitations = _required(limitations, 'limitations'),
        steps = _validatedSteps(steps);

  final String code;
  final String title;
  final String purpose;
  final String limitations;
  final List<String> steps;
  final DateTime? archivedAt;

  bool get isActive => archivedAt == null;

  AnalysisMethodCatalogEntry copyWith({
    String? title,
    String? purpose,
    String? limitations,
    List<String>? steps,
    DateTime? archivedAt,
    bool restore = false,
  }) =>
      AnalysisMethodCatalogEntry(
        code: code,
        title: title ?? this.title,
        purpose: purpose ?? this.purpose,
        limitations: limitations ?? this.limitations,
        steps: steps ?? this.steps,
        archivedAt: restore ? null : archivedAt ?? this.archivedAt,
      );

  static String _required(String value, String name) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, name, 'O valor não pode ser vazio.');
    }
    return normalized;
  }

  static List<String> _validatedSteps(List<String> values) {
    if (values.isEmpty) {
      throw ArgumentError.value(values, 'steps', 'Informe ao menos uma etapa.');
    }
    return List.unmodifiable(
      values.map((value) => _required(value, 'step')),
    );
  }
}
