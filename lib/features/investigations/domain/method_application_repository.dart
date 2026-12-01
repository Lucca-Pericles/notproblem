import 'method_application.dart';

abstract interface class MethodApplicationRepository {
  Future<List<MethodApplication>> listForOccurrence(String occurrenceId);

  Future<MethodApplication?> find({
    required String occurrenceId,
    required String methodCode,
  });

  Future<MethodApplication> getOrCreate({
    required String occurrenceId,
    required String methodCode,
  });

  Future<MethodApplication> saveDraft({
    required String applicationId,
    required Map<String, dynamic> answers,
  });

  Future<MethodApplication> complete({
    required String applicationId,
    required Map<String, dynamic> answers,
    required Map<String, dynamic> finalSummary,
  });
}
