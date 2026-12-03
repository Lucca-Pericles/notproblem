class LearningRecord {
  const LearningRecord({
    required this.id,
    required this.authorId,
    required this.title,
    required this.contextSummary,
    required this.lessonLearned,
    required this.createdAt,
    this.occurrenceId,
    this.investigationId,
    this.methodApplicationId,
    this.methodUsed,
    this.actionTaken,
    this.tags = const [],
  });

  final String id;
  final String authorId;
  final String title;
  final String contextSummary;
  final String lessonLearned;
  final DateTime createdAt;
  final String? occurrenceId;
  final String? investigationId;
  final String? methodApplicationId;
  final String? methodUsed;
  final String? actionTaken;
  final List<String> tags;

  bool get isValid =>
      id.trim().isNotEmpty &&
      authorId.trim().isNotEmpty &&
      title.trim().isNotEmpty &&
      contextSummary.trim().isNotEmpty &&
      lessonLearned.trim().isNotEmpty;

  LearningRecord copyWith({
    String? id,
    String? authorId,
    String? title,
    String? contextSummary,
    String? lessonLearned,
    DateTime? createdAt,
    String? occurrenceId,
    String? investigationId,
    String? methodApplicationId,
    String? methodUsed,
    String? actionTaken,
    List<String>? tags,
  }) {
    return LearningRecord(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      title: title ?? this.title,
      contextSummary: contextSummary ?? this.contextSummary,
      lessonLearned: lessonLearned ?? this.lessonLearned,
      createdAt: createdAt ?? this.createdAt,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      investigationId: investigationId ?? this.investigationId,
      methodApplicationId: methodApplicationId ?? this.methodApplicationId,
      methodUsed: methodUsed ?? this.methodUsed,
      actionTaken: actionTaken ?? this.actionTaken,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'author_id': authorId,
      'title': title,
      'context_summary': contextSummary,
      'lesson_learned': lessonLearned,
      'created_at': createdAt.toUtc().toIso8601String(),
      'occurrence_id': occurrenceId,
      'investigation_id': investigationId,
      'method_application_id': methodApplicationId,
      'method_used': methodUsed,
      'action_taken': actionTaken,
      'tags': tags,
    };
  }

  factory LearningRecord.fromMap(Map<String, dynamic> map) {
    final rawTags = map['tags'];
    final parsedTags = rawTags is List
        ? rawTags.map((item) => item.toString()).toList(growable: false)
        : const <String>[];

    return LearningRecord(
      id: map['id'] as String,
      authorId: map['author_id'] as String,
      title: map['title'] as String,
      contextSummary: map['context_summary'] as String,
      lessonLearned: map['lesson_learned'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      occurrenceId: map['occurrence_id'] as String?,
      investigationId: map['investigation_id'] as String?,
      methodApplicationId: map['method_application_id'] as String?,
      methodUsed: map['method_used'] as String?,
      actionTaken: map['action_taken'] as String?,
      tags: parsedTags,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LearningRecord) return false;
    return id == other.id &&
        authorId == other.authorId &&
        title == other.title &&
        contextSummary == other.contextSummary &&
        lessonLearned == other.lessonLearned &&
        createdAt == other.createdAt &&
        occurrenceId == other.occurrenceId &&
        investigationId == other.investigationId &&
        methodApplicationId == other.methodApplicationId &&
        methodUsed == other.methodUsed &&
        actionTaken == other.actionTaken &&
        _listEquals(tags, other.tags);
  }

  @override
  int get hashCode => Object.hash(
        id,
        authorId,
        title,
        contextSummary,
        lessonLearned,
        createdAt,
        occurrenceId,
        investigationId,
        methodApplicationId,
        methodUsed,
        actionTaken,
        Object.hashAll(tags),
      );

  static bool _listEquals(List<String> a, List<String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
