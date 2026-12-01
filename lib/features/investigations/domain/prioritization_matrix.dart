class PrioritizationCriterion {
  const PrioritizationCriterion({
    required this.name,
    required this.weight,
  });

  factory PrioritizationCriterion.fromJson(Map<String, dynamic> json) =>
      PrioritizationCriterion(
        name: json['name'] as String? ?? '',
        weight: (json['weight'] as num?)?.toDouble() ?? 0,
      );

  final String name;
  final double weight;

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'weight': weight,
      };
}

class PrioritizationAlternative {
  const PrioritizationAlternative({
    required this.name,
    required this.scores,
  });

  factory PrioritizationAlternative.fromJson(Map<String, dynamic> json) {
    final rawScores = json['scores'];
    return PrioritizationAlternative(
      name: json['name'] as String? ?? '',
      scores: rawScores is Map
          ? rawScores.map(
              (key, value) => MapEntry(
                key.toString(),
                value is num ? value.toDouble() : double.nan,
              ),
            )
          : const <String, double>{},
    );
  }

  final String name;
  final Map<String, double> scores;

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'scores': scores,
      };
}

class RankedAlternative {
  const RankedAlternative({
    required this.name,
    required this.weightedScore,
    required this.originalIndex,
  });

  final String name;
  final double weightedScore;
  final int originalIndex;
}

class PrioritizationMatrix {
  const PrioritizationMatrix({
    required this.criteria,
    required this.alternatives,
  });

  factory PrioritizationMatrix.fromJson(Map<String, dynamic> json) {
    final rawCriteria = json['criteria'];
    final rawAlternatives = json['alternatives'];
    return PrioritizationMatrix(
      criteria: rawCriteria is List
          ? rawCriteria
              .whereType<Map>()
              .map(
                (item) => PrioritizationCriterion.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false)
          : const <PrioritizationCriterion>[],
      alternatives: rawAlternatives is List
          ? rawAlternatives
              .whereType<Map>()
              .map(
                (item) => PrioritizationAlternative.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false)
          : const <PrioritizationAlternative>[],
    );
  }

  final List<PrioritizationCriterion> criteria;
  final List<PrioritizationAlternative> alternatives;

  List<String> get validationErrors {
    final errors = <String>[];
    if (criteria.isEmpty) {
      errors.add('Cadastre pelo menos um critério.');
    }
    if (alternatives.length < 2) {
      errors.add('Cadastre pelo menos duas alternativas.');
    }

    final criterionNames = criteria.map((item) => item.name.trim()).toList();
    if (criterionNames.any((name) => name.isEmpty) ||
        criterionNames.toSet().length != criterionNames.length) {
      errors.add('Use nomes únicos e preenchidos para os critérios.');
    }
    if (criteria.any((item) => !item.weight.isFinite || item.weight <= 0)) {
      errors.add('Use pesos maiores que zero.');
    }

    final alternativeNames =
        alternatives.map((item) => item.name.trim()).toList();
    if (alternativeNames.any((name) => name.isEmpty) ||
        alternativeNames.toSet().length != alternativeNames.length) {
      errors.add('Use nomes únicos e preenchidos para as alternativas.');
    }

    final hasInvalidScore = alternatives.any(
      (alternative) => criteria.any((criterion) {
        final score = alternative.scores[criterion.name];
        return score == null || !score.isFinite || score < 0 || score > 10;
      }),
    );
    if (hasInvalidScore) {
      errors.add('Use notas entre 0 e 10 para todos os critérios.');
    }
    return List<String>.unmodifiable(errors);
  }

  bool get isValid => validationErrors.isEmpty;

  List<RankedAlternative> get ranking {
    if (!isValid) {
      throw StateError('Corrija a matriz antes de calcular o ranking.');
    }
    final totalWeight = criteria.fold<double>(
      0,
      (total, criterion) => total + criterion.weight,
    );
    final values = <RankedAlternative>[
      for (var index = 0; index < alternatives.length; index++)
        RankedAlternative(
          name: alternatives[index].name.trim(),
          weightedScore: criteria.fold<double>(
                0,
                (total, criterion) =>
                    total +
                    alternatives[index].scores[criterion.name]! *
                        criterion.weight,
              ) /
              totalWeight,
          originalIndex: index,
        ),
    ];
    values.sort((left, right) {
      final scoreOrder = right.weightedScore.compareTo(left.weightedScore);
      return scoreOrder != 0
          ? scoreOrder
          : left.originalIndex.compareTo(right.originalIndex);
    });
    return List<RankedAlternative>.unmodifiable(values);
  }

  Map<String, dynamic> toJson() => {
        'criteria': criteria.map((item) => item.toJson()).toList(),
        'alternatives': alternatives.map((item) => item.toJson()).toList(),
      };

  String get finalSummary {
    final lines = <String>[
      'Critérios: ${criteria.map((item) => '${item.name.trim()} (peso ${item.weight.toStringAsFixed(2)})').join(', ')}',
      for (var index = 0; index < ranking.length; index++)
        '${index + 1}º ${ranking[index].name}: ${ranking[index].weightedScore.toStringAsFixed(2)}',
      'Recomendação: ${ranking.first.name}',
    ];
    return lines.join('\n');
  }
}

