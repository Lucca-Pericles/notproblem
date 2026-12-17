import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/page_columns.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../auth/presentation/widgets/auth_scope.dart';
import '../../domain/learning_record.dart';
import '../../domain/learning_record_repository.dart';
import '../../domain/learning_record_search_service.dart';
import '../../domain/learning_record_service.dart';

class LearningRecordsPage extends StatefulWidget {
  const LearningRecordsPage({
    this.repository,
    super.key,
  });

  final LearningRecordRepository? repository;

  @override
  State<LearningRecordsPage> createState() => _LearningRecordsPageState();
}

class _LearningRecordsPageState extends State<LearningRecordsPage> {
  static const _methods = <String>[
    'Todos',
    '5 Porquês',
    'Ishikawa',
    'Retrospectiva Ágil',
  ];

  final _searchController = TextEditingController();
  final _titleController = TextEditingController();
  final _contextController = TextEditingController();
  final _lessonController = TextEditingController();
  final _actionController = TextEditingController();
  final _tagsController = TextEditingController();

  final _searchService = const LearningRecordSearchService();

  LearningRecordService? _service;
  List<LearningRecord> _records = const [];
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  String? _formError;
  String _selectedMethod = 'Todos';
  String? _selectedTag;

  @override
  void initState() {
    super.initState();
    if (widget.repository != null) {
      _service = LearningRecordService(widget.repository!);
    }
    _loadRecords();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _titleController.dispose();
    _contextController.dispose();
    _lessonController.dispose();
    _actionController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _loadRecords() async {
    final repo = widget.repository;
    if (repo == null) {
      setState(() {
        _loading = false;
        _records = const [];
      });
      return;
    }

    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final items = await repo.fetchAll();
      if (!mounted) return;
      setState(() {
        _records = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Não foi possível carregar os aprendizados: $error';
        _loading = false;
      });
    }
  }

  Future<void> _submitForm() async {
    final service = _service;
    if (service == null) return;

    final user = AuthScope.of(context).user;
    final authorId = user?.id ?? 'local-user';
    final now = DateTime.now().toUtc();
    final rawTags = _tagsController.text.split(',');
    final method = _selectedMethod == 'Todos' ? null : _selectedMethod;

    final draft = LearningRecord(
      id: 'rec-${now.microsecondsSinceEpoch}',
      authorId: authorId,
      title: _titleController.text,
      contextSummary: _contextController.text,
      lessonLearned: _lessonController.text,
      methodUsed: method,
      actionTaken: _actionController.text,
      tags: rawTags,
      createdAt: now,
    );

    setState(() {
      _saving = true;
      _formError = null;
    });

    try {
      final created = await service.createRecord(draft);
      if (!mounted) return;
      _titleController.clear();
      _contextController.clear();
      _lessonController.clear();
      _actionController.clear();
      _tagsController.clear();

      setState(() {
        _records = [created, ..._records];
        _saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aprendizado registrado com sucesso.')),
      );
    } on LearningRecordValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _formError = error.message;
        _saving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _formError = 'Erro ao salvar registro: $error';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableTags = _searchService.collectAvailableTags(_records);
    final filtered = _searchService.filter(
      _records,
      query: _searchController.text,
      methodUsed: _selectedMethod == 'Todos' ? null : _selectedMethod,
      tag: _selectedTag,
    );

    return AppShell(
      currentRoute: AppRoutes.learningRecords,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'Registros de Aprendizado',
            subtitle:
                'Documente lições práticas, métodos aplicados e ações para evitar recorrências.',
          ),
          const SizedBox(height: AppSpacing.xl),
          PageColumns(
            main: SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Novo registro de aprendizado',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Título',
                      hintText: 'Ex.: Falha no deploy por variável ausente',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _contextController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Contexto',
                      hintText: 'O que estava acontecendo quando o problema surgiu?',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _lessonController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Lição aprendida',
                      hintText: 'Qual regra ou entendimento ficou claro para o time?',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _actionController,
                    decoration: const InputDecoration(
                      labelText: 'Ação tomada (opcional)',
                      hintText: 'Ex.: Adicionada validação automática no pipeline',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _tagsController,
                    decoration: const InputDecoration(
                      labelText: 'Tags separadas por vírgula (opcional)',
                      hintText: 'Ex.: ci-cd, deploy, qualidade',
                    ),
                  ),
                  if (_formError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _formError!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: (_saving || _service == null) ? null : _submitForm,
                    icon: const Icon(Icons.add_task_rounded),
                    label: Text(_saving ? 'Salvando...' : 'Salvar aprendizado'),
                  ),
                ],
              ),
            ),
            aside: Column(
              children: [
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Buscar e filtrar aprendizados',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Buscar por palavra-chave',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: _methods.map((method) {
                          final selected = _selectedMethod == method;
                          return ChoiceChip(
                            label: Text(method),
                            selected: selected,
                            onSelected: (_) {
                              setState(() => _selectedMethod = method);
                            },
                          );
                        }).toList(),
                      ),
                      if (availableTags.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: availableTags.map((tag) {
                            final selected = _selectedTag == tag;
                            return FilterChip(
                              label: Text('#$tag'),
                              selected: selected,
                              onSelected: (isSelected) {
                                setState(() {
                                  _selectedTag = isSelected ? tag : null;
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SectionCard(
                  child: _buildListBody(context, filtered),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListBody(BuildContext context, List<LearningRecord> items) {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_loadError != null) {
      return Text(_loadError!);
    }

    if (items.isEmpty) {
      return const Text(
        'Nenhum registro de aprendizado encontrado para os filtros atuais.',
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 28),
      itemBuilder: (context, index) {
        final item = items[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              children: [
                Text(item.title, style: Theme.of(context).textTheme.titleLarge),
                if (item.methodUsed != null)
                  StatusBadge(label: item.methodUsed!),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text('Contexto: ${item.contextSummary}'),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Lição aprendida: ${item.lessonLearned}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (item.actionTaken != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text('Ação tomada: ${item.actionTaken!}'),
            ],
            if (item.tags.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: item.tags
                    .map((tag) => Chip(label: Text('#$tag')))
                    .toList(),
              ),
            ],
          ],
        );
      },
    );
  }
}
