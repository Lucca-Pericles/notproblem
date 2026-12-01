class PdcaAnalysis {
  const PdcaAnalysis({
    required this.plan,
    required this.doStep,
    required this.check,
    required this.act,
  });

  factory PdcaAnalysis.fromJson(Map<String, dynamic> json) => PdcaAnalysis(
        plan: json['plan'] as String? ?? '',
        doStep: json['do'] as String? ?? '',
        check: json['check'] as String? ?? '',
        act: json['act'] as String? ?? '',
      );

  final String plan;
  final String doStep;
  final String check;
  final String act;

  List<String> get validationErrors {
    final errors = <String>[];
    if (!_isValidStep(plan)) errors.add('Preencha a etapa Plan.');
    if (!_isValidStep(doStep)) errors.add('Preencha a etapa Do.');
    if (!_isValidStep(check)) errors.add('Preencha a etapa Check.');
    if (!_isValidStep(act)) errors.add('Preencha a etapa Act.');
    return List<String>.unmodifiable(errors);
  }

  bool get isValid => validationErrors.isEmpty;

  Map<String, dynamic> toJson() => {
        'plan': plan.trim(),
        'do': doStep.trim(),
        'check': check.trim(),
        'act': act.trim(),
      };

  String get finalSummary {
    if (!isValid) {
      throw StateError('Preencha as quatro etapas do PDCA antes de finalizar.');
    }
    return [
      'Plan: ${plan.trim()}',
      'Do: ${doStep.trim()}',
      'Check: ${check.trim()}',
      'Act: ${act.trim()}',
    ].join('\n');
  }

  static bool _isValidStep(String value) {
    final length = value.trim().length;
    return length >= 2 && length <= 4000;
  }
}

