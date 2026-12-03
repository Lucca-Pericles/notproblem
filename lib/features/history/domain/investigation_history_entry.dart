import '../../actions/domain/action_follow_up.dart';

class InvestigationHistoryEntry {
  InvestigationHistoryEntry({
    required this.followUpId,
    required this.occurrenceId,
    required this.occurrenceTitle,
    required this.project,
    required this.occurredOn,
    required this.context,
    required this.impact,
    this.investigationId,
    this.methodApplicationId,
    this.methodUsed = '5 Porquês',
    this.analysisSummary,
    required List<String> fiveWhys,
    required this.probableCause,
    required this.action,
    required this.responsible,
    required this.dueDate,
    required this.expectedResult,
    required this.indicator,
    required this.status,
    required this.observedResult,
    required this.outcome,
    required this.evaluatedAt,
    required List<InvestigationHistoryNote> notes,
    required this.lessonLearned,
    required this.learningRecordedAt,
  })  : fiveWhys = List.unmodifiable(fiveWhys),
        notes = List.unmodifiable(notes);

  final String followUpId;
  final String occurrenceId;
  final String occurrenceTitle;
  final String project;
  final DateTime occurredOn;
  final String context;
  final String impact;
  final String? investigationId;
  final String? methodApplicationId;
  final String methodUsed;
  final String? analysisSummary;
  final List<String> fiveWhys;
  final String probableCause;
  final String action;
  final String responsible;
  final DateTime dueDate;
  final String expectedResult;
  final String indicator;
  final ActionFollowUpStatus status;
  final String? observedResult;
  final ActionOutcome? outcome;
  final DateTime evaluatedAt;
  final List<InvestigationHistoryNote> notes;
  final String? lessonLearned;
  final DateTime? learningRecordedAt;
}

class InvestigationHistoryNote {
  const InvestigationHistoryNote({
    required this.note,
    required this.createdAt,
  });

  final String note;
  final DateTime createdAt;
}
