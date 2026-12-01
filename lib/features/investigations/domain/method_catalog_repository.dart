import 'analysis_method_catalog.dart';

abstract interface class MethodCatalogRepository {
  Future<List<AnalysisMethodCatalogEntry>> listAll();

  Future<List<AnalysisMethodCatalogEntry>> listActive();

  Future<void> archive(String methodCode);

  Future<void> restore(String methodCode);
}
