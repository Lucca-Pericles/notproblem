import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/analysis_method_catalog.dart';
import '../domain/method_catalog_repository.dart';

class SupabaseMethodCatalogRepository implements MethodCatalogRepository {
  SupabaseMethodCatalogRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<AnalysisMethodCatalogEntry>> listAll() async {
    final rows = await _client.from('analysis_methods').select().order('title');
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<List<AnalysisMethodCatalogEntry>> listActive() async {
    final rows = await _client
        .from('analysis_methods')
        .select()
        .isFilter('archived_at', null)
        .order('title');
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<void> archive(String methodCode) async {
    await _client.rpc(
      'archive_analysis_method',
      params: {'method_code': methodCode},
    );
  }

  @override
  Future<void> restore(String methodCode) async {
    await _client.rpc(
      'restore_analysis_method',
      params: {'method_code': methodCode},
    );
  }

  AnalysisMethodCatalogEntry _fromRow(Map<String, dynamic> row) =>
      AnalysisMethodCatalogEntry(
        code: row['code'] as String,
        title: row['title'] as String,
        purpose: row['purpose'] as String,
        limitations: row['limitations'] as String,
        steps: (row['steps'] as List<dynamic>).cast<String>(),
        archivedAt: row['archived_at'] == null
            ? null
            : DateTime.parse(row['archived_at'] as String).toUtc(),
      );
}
