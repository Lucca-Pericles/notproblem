import 'learning_record.dart';

abstract interface class LearningRecordRepository {
  Future<List<LearningRecord>> fetchAll();

  Future<LearningRecord?> findById(String id);

  Future<LearningRecord> create(LearningRecord record);

  Future<LearningRecord> update(LearningRecord record);
}
