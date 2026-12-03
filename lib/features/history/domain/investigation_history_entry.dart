import '../../actions/domain/action_follow_up.dart';
import '../../investigations/domain/analysis_method_catalog.dart';
import '../../occurrences/domain/occurrence.dart';

class InvestigationHistoryEntry {
  InvestigationHistoryEntry({
    required this.followUpId,
    String? id,
    required this.occurrenceId,
    required this.occurrenceTitle,
    required this.project,
    required this.occurredOn,
    required this.context,
    required this.impact,
    this.investigationId,
    this.methodApplicationId,
    this.actionPlanId,
    this.actionPlanStatus,
    this.methodUsed = '5 Porquês',
    this.analysisSummary,
    this.analysisMethod,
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
    required this.stage,
  })  : fiveWhys = List.unmodifiable(fiveWhys),
        notes = List.unmodifiable(notes),
        id = id ?? followUpId!;

  InvestigationHistoryEntry.partial({
    required this.id,
    required this.occurrenceId,
    required this.occurrenceTitle,
    required this.project,
    required this.occurredOn,
    required this.context,
    required this.impact,
    required this.stage,
    this.investigationId,
    this.methodApplicationId,
    this.actionPlanId,
    this.actionPlanStatus,
    required this.methodUsed,
    this.analysisSummary,
    this.analysisMethod,
    List<String> fiveWhys = const [],
  })  : followUpId = null,
        fiveWhys = List.unmodifiable(fiveWhys),
        probableCause = '',
        action = '',
        responsible = '',
        dueDate = occurredOn,
        expectedResult = '',
        indicator = '',
        status = ActionFollowUpStatus.notStarted,
        observedResult = null,
        outcome = null,
        evaluatedAt = occurredOn,
        notes = const [],
        lessonLearned = null,
        learningRecordedAt = null;

  final String id;
  final String? followUpId;
  final String occurrenceId;
  final String occurrenceTitle;
  final String project;
  final DateTime occurredOn;
  final String context;
  final String impact;
  final String? investigationId;
  final String? methodApplicationId;
  final String? actionPlanId;
  final String? actionPlanStatus;
  final String methodUsed;
  final String? analysisSummary;
  final AnalysisMethodCatalogEntry? analysisMethod;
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
  final OccurrenceStatus stage;

  bool get isPartial => followUpId == null;
}

class InvestigationHistoryNote {
  const InvestigationHistoryNote({
    required this.note,
    required this.createdAt,
  });

  final String note;
  final DateTime createdAt;
}