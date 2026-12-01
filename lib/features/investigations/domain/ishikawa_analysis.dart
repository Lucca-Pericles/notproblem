enum IshikawaCategory {
  people('people', 'Pessoas'),
  processes('processes', 'Processos'),
  machines('machines', 'Máquinas'),
  materials('materials', 'Materiais'),
  measurements('measurements', 'Medidas'),
  environment('environment', 'Ambiente');

  const IshikawaCategory(this.value, this.label);

  final String value;
  final String label;
}

class IshikawaAnalysis {
  IshikawaAnalysis({
    required String problem,
    required Map<IshikawaCategory, List<String>> causes,
    required String prioritizedCause,
  })  : problem = problem.trim(),
        causes = Map<IshikawaCategory, List<String>>.unmodifiable({
          for (final category in IshikawaCategory.values)
            category: List<String>.unmodifiable(
              (causes[category] ?? const <String>[])
                  .map((cause) => cause.trim())
                  .where((cause) => cause.isNotEmpty),
            ),
        }),
        prioritizedCause = prioritizedCause.trim();

  factory IshikawaAnalysis.empty({required String problem}) =>
      IshikawaAnalysis(
        problem: problem,
        causes: {
          for (final category in IshikawaCategory.values)
            category: const <String>[],
        },
        prioritizedCause: '',
      );

  factory IshikawaAnalysis.fromJson(Map<String, dynamic> json) {
    final rawCauses = json['causes'];
    final causes = <IshikawaCategory, List<String>>{};
    for (final category in IshikawaCategory.values) {
      final rawValues = rawCauses is Map ? rawCauses[category.value] : null;
      causes[category] = rawValues is List
          ? rawValues.whereType<String>().toList(growable: false)
          : const <String>[];
    }
    return IshikawaAnalysis(
      problem: json['problem'] as String? ?? '',
      causes: causes,
      prioritizedCause: json['prioritizedCause'] as String? ?? '',
    );
  }

  final String problem;
  final Map<IshikawaCategory, List<String>> causes;
  final String prioritizedCause;

  List<String> get allCauses => List<String>.unmodifiable(
        IshikawaCategory.values.expand((category) => causes[category]!),
      );

  List<String> get validationErrors {
    final errors = <String>[];
    if (problem.length < 2) {
      errors.add('Informe o problema analisado.');
    }
    if (allCauses.isEmpty) {
      errors.add('Registre pelo menos uma causa.');
    }
    if (prioritizedCause.isEmpty || !allCauses.contains(prioritizedCause)) {
      errors.add(
        'Selecione uma causa priorizada entre as causas registradas.',
      );
    }
    return List<String>.unmodifiable(errors);
  }

  bool get isValid => validationErrors.isEmpty;

  Map<String, dynamic> toJson() => {
        'problem': problem,
        'causes': {
          for (final category in IshikawaCategory.values)
            category.value: causes[category],
        },
        'prioritizedCause': prioritizedCause,
      };

  String get finalSummary {
    if (!isValid) {
      throw StateError('Corrija a análise de Ishikawa antes de finalizar.');
    }
    final lines = <String>['Problema: $problem'];
    for (final category in IshikawaCategory.values) {
      final values = causes[category]!;
      lines.add(
        '${category.label}: ${values.isEmpty ? 'Nenhuma causa registrada' : values.join(', ')}',
      );
    }
    lines.add('Causa priorizada: $prioritizedCause');
    return lines.join('\n');
  }
}

