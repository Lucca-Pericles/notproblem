import 'learning_record.dart';

class LearningRecordSearchService {
  const LearningRecordSearchService();

  List<LearningRecord> filter(
    List<LearningRecord> records, {
    String? query,
    String? methodUsed,
    String? tag,
  }) {
    final normalizedQuery = query?.trim().toLowerCase() ?? '';
    final normalizedMethod = methodUsed?.trim().toLowerCase() ?? '';
    final normalizedTag = tag?.trim().toLowerCase() ?? '';

    return records.where((record) {
      if (normalizedMethod.isNotEmpty) {
        final recordMethod = record.methodUsed?.trim().toLowerCase() ?? '';
        if (recordMethod != normalizedMethod) return false;
      }

      if (normalizedTag.isNotEmpty) {
        final hasTag = record.tags.any((t) => t.trim().toLowerCase() == normalizedTag);
        if (!hasTag) return false;
      }

      if (normalizedQuery.isNotEmpty) {
        final haystacks = <String>[
          record.title,
          record.contextSummary,
          record.lessonLearned,
          record.actionTaken ?? '',
          record.methodUsed ?? '',
          ...record.tags,
        ];
        final matchesQuery = haystacks.any(
          (text) => text.toLowerCase().contains(normalizedQuery),
        );
        if (!matchesQuery) return false;
      }

      return true;
    }).toList(growable: false);
  }

  List<String> collectAvailableTags(List<LearningRecord> records) {
    final tags = <String>{};
    for (final record in records) {
      for (final tag in record.tags) {
        final cleaned = tag.trim().toLowerCase();
        if (cleaned.isNotEmpty) tags.add(cleaned);
      }
    }
    final sorted = tags.toList()..sort();
    return List<String>.unmodifiable(sorted);
  }
}
