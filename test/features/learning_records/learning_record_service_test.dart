import 'package:flutter_test/flutter_test.dart';
import 'package:agile_knowledge/features/learning_records/domain/learning_record.dart';
import 'package:agile_knowledge/features/learning_records/domain/learning_record_repository.dart';
import 'package:agile_knowledge/features/learning_records/domain/learning_record_search_service.dart';
import 'package:agile_knowledge/features/learning_records/domain/learning_record_service.dart';

class _InMemoryLearningRecordRepository implements LearningRecordRepository {
  final List<LearningRecord> items = [];

  @override
  Future<List<LearningRecord>> fetchAll() async => List.unmodifiable(items);

  @override
  Future<LearningRecord?> findById(String id) async {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<LearningRecord> create(LearningRecord record) async {
    items.add(record);
    return record;
  }

  @override
  Future<LearningRecord> update(LearningRecord record) async {
    final index = items.indexWhere((item) => item.id == record.id);
    if (index >= 0) {
      items[index] = record;
    }
    return record;
  }
}

void main() {
  group('LearningRecordService', () {
    late _InMemoryLearningRecordRepository repository;
    late LearningRecordService service;

    final baseRecord = LearningRecord(
      id: 'rec-1',
      authorId: 'user-1',
      title: 'Falha no deploy em staging',
      contextSummary: 'Build falhou após alterar variáveis de ambiente.',
      lessonLearned: 'Checar variáveis obrigatórias antes de publicar.',
      methodUsed: '5 Porquês',
      actionTaken: 'Adicionar etapa de validação no pipeline.',
      tags: const ['CI/CD', ' ci/cd ', 'Staging Deploy', ''],
      createdAt: DateTime.utc(2026, 11, 30, 19, 0),
    );

    setUp(() {
      repository = _InMemoryLearningRecordRepository();
      service = LearningRecordService(repository);
    });

    test('normaliza tags sem duplicatas e salva registro válido', () async {
      final created = await service.createRecord(baseRecord);

      expect(repository.items, hasLength(1));
      expect(created.tags, equals(['ci/cd', 'staging-deploy']));
    });

    test('rejeita título curto com LearningRecordValidationException', () async {
      final invalid = baseRecord.copyWith(title: 'Ops');

      expect(
        () => service.createRecord(invalid),
        throwsA(isA<LearningRecordValidationException>()),
      );
      expect(repository.items, isEmpty);
    });

    test('rejeita lição aprendida curta demais', () async {
      final invalid = baseRecord.copyWith(lessonLearned: 'Curto');

      expect(
        () => service.createRecord(invalid),
        throwsA(isA<LearningRecordValidationException>()),
      );
    });
  });

  group('LearningRecordSearchService', () {
    const searchService = LearningRecordSearchService();

    final records = [
      LearningRecord(
        id: '1',
        authorId: 'u1',
        title: 'Latência alta na API',
        contextSummary: 'Endpoint de busca demorando 3s sob carga.',
        lessonLearned: 'Adicionar índice composto melhora consultas.',
        methodUsed: '5 Porquês',
        actionTaken: 'Criar índice no banco.',
        tags: const ['performance', 'api'],
        createdAt: DateTime.utc(2026, 11, 28),
      ),
      LearningRecord(
        id: '2',
        authorId: 'u2',
        title: 'Erro de permissão no RLS',
        contextSummary: 'Usuário autenticado bloqueado ao inserir.',
        lessonLearned: 'Validar policy WITH CHECK com auth.uid().',
        methodUsed: 'Ishikawa',
        actionTaken: 'Ajustar política SQL.',
        tags: const ['supabase', 'security'],
        createdAt: DateTime.utc(2026, 11, 30),
      ),
    ];

    test('filtra por termo, método e tag combinados', () {
      final filtered = searchService.filter(
        records,
        query: 'índice',
        methodUsed: '5 Porquês',
        tag: 'performance',
      );

      expect(filtered, hasLength(1));
      expect(filtered.first.id, '1');
    });

    test('coleta tags únicas ordenadas alfabeticamente', () {
      final tags = searchService.collectAvailableTags(records);
      expect(tags, equals(['api', 'performance', 'security', 'supabase']));
    });
  });
}
