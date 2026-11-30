import 'learning_record.dart';
import 'learning_record_repository.dart';

class LearningRecordValidationException implements Exception {
  const LearningRecordValidationException(this.message);

  final String message;

  @override
  String toString() => 'LearningRecordValidationException: $message';
}

class LearningRecordService {
  const LearningRecordService(this._repository);

  final LearningRecordRepository _repository;

  static const int minTitleLength = 4;
  static const int minContextLength = 8;
  static const int minLessonLength = 8;

  LearningRecord prepareAndValidate(LearningRecord draft) {
    final title = draft.title.trim();
    final contextSummary = draft.contextSummary.trim();
    final lessonLearned = draft.lessonLearned.trim();
    final methodUsed = _normalizeOptional(draft.methodUsed);
    final actionTaken = _normalizeOptional(draft.actionTaken);
    final tags = normalizeTags(draft.tags);

    if (draft.id.trim().isEmpty) {
      throw const LearningRecordValidationException(
        'O identificador do registro é obrigatório.',
      );
    }
    if (draft.authorId.trim().isEmpty) {
      throw const LearningRecordValidationException(
        'O autor do registro é obrigatório.',
      );
    }
    if (title.length < minTitleLength) {
      throw const LearningRecordValidationException(
        'O título deve ter pelo menos $minTitleLength caracteres.',
      );
    }
    if (contextSummary.length < minContextLength) {
      throw const LearningRecordValidationException(
        'O resumo do contexto deve ter pelo menos $minContextLength caracteres.',
      );
    }
    if (lessonLearned.length < minLessonLength) {
      throw const LearningRecordValidationException(
        'A lição aprendida deve ter pelo menos $minLessonLength caracteres.',
      );
    }

    return draft.copyWith(
      title: title,
      contextSummary: contextSummary,
      lessonLearned: lessonLearned,
      methodUsed: methodUsed,
      actionTaken: actionTaken,
      tags: tags,
    );
  }

  Future<LearningRecord> createRecord(LearningRecord draft) async {
    final normalized = prepareAndValidate(draft);
    return _repository.create(normalized);
  }

  Future<LearningRecord> updateRecord(LearningRecord record) async {
    final normalized = prepareAndValidate(record);
    return _repository.update(normalized);
  }

  static List<String> normalizeTags(Iterable<String> rawTags) {
    final seen = <String>{};
    final result = <String>[];

    for (final raw in rawTags) {
      final cleaned = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
      if (cleaned.isEmpty) continue;
      if (seen.add(cleaned)) {
        result.add(cleaned);
      }
    }

    return List<String>.unmodifiable(result);
  }

  static String? _normalizeOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
