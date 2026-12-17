import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../auth/presentation/widgets/auth_scope.dart';
import '../../domain/analysis_method_catalog.dart';
import '../../domain/method_catalog_repository.dart';

class MethodCatalogAdminPage extends StatefulWidget {
  const MethodCatalogAdminPage({this.repository, super.key});
  final MethodCatalogRepository? repository;

  @override
  State<MethodCatalogAdminPage> createState() =>
      _MethodCatalogAdminPageState();
}

class _MethodCatalogAdminPageState extends State<MethodCatalogAdminPage> {
  late Future<List<AnalysisMethodCatalogEntry>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = widget.repository?.listAll() ??
        Future.value(const <AnalysisMethodCatalogEntry>[]);
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user!;
    return AppShell(
      currentRoute: AppRoutes.methodCatalogAdmin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'Métodos de análise',
            subtitle: 'Arquive métodos sem apagar aplicações anteriores.',
          ),
          const SizedBox(height: AppSpacing.xl),
          if (!user.isAdmin)
            const SectionCard(
              child: Text('Acesso restrito a administradores.'),
            )
          else
            FutureBuilder<List<AnalysisMethodCatalogEntry>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Text('Não foi possível carregar o catálogo.');
                }
                final methods = snapshot.data ?? const [];
                return Column(
                  children: [
                    for (final method in methods) ...[
                      SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(method.title, style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: AppSpacing.xs),
                            Text(method.purpose),
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                StatusBadge(
                                  label: method.isActive ? 'Ativo' : 'Arquivado',
                                  tone: method.isActive ? BadgeTone.success : BadgeTone.warning,
                                ),
                                OutlinedButton(
                                  onPressed: () => _toggle(method),
                                  child: Text(method.isActive ? 'Arquivar' : 'Reativar'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Future<void> _toggle(AnalysisMethodCatalogEntry method) async {
    try {
      if (method.isActive) {
        await widget.repository!.archive(method.code);
      } else {
        await widget.repository!.restore(method.code);
      }
      if (mounted) setState(_reload);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível alterar o método.')),
        );
      }
    }
  }
}
