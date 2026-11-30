import 'package:flutter_test/flutter_test.dart';
import 'package:agile_knowledge/features/learning_records/domain/learning_record.dart';

void main() {
  group('LearningRecord', () {
    final sample = LearningRecord(
      id: 'rec-1',
      authorId: 'user-1',
      title: 'Deploy falhando por variável ausente',
      contextSummary: 'Pipeline de staging quebrou após mudança de ambiente.',
      lessonLearned: 'Validar variáveis obrigatórias antes do build.',
      methodUsed: '5 Porquês',
      actionTaken: 'Adicionado step de verificação de env no workflow.',
      tags: const ['ci-cd', 'staging'],
      createdAt: DateTime.utc(2026, 11, 30, 19, 0),
    );

    test('valida campos obrigatórios corretamente', () {
      expect(sample.isValid, isTrue);

      final invalid = sample.copyWith(title: '   ');
      expect(invalid.isValid, isFalse);
    });

    test('serializa e desserializa via toMap e fromMap', () {
      final map = sample.toMap();
      final restored = LearningRecord.fromMap(map);

      expect(restored, equals(sample));
    });

    test('copyWith atualiza apenas os campos informados', () {
      final updated = sample.copyWith(lessonLearned: 'Novo aprendizado');

      expect(updated.lessonLearned, 'Novo aprendizado');
      expect(updated.title, sample.title);
      expect(updated.id, sample.id);
    });
  });
}
