import 'package:crm_api/crm_api.dart';

/// Contrato de catálogos dim-* (selects, filtros, combinaciones de estatus).
abstract interface class CatalogDataSource {
  Future<Result<List<DimItemDto>>> acciones();
  Future<Result<List<DimItemDto>>> tiposContacto();
  Future<Result<List<DimItemDto>>> grupos();
  Future<Result<List<DimItemDto>>> status();
  Future<Result<List<DimItemDto>>> statusEspecificos();
  Future<Result<List<StatusAccionTernaDto>>> statusAccionComercial();
}

/// Catálogos dim-* para selects (producto, tipo contacto, grupos).
class CatalogAppRepository implements CatalogDataSource {
  CatalogAppRepository(this.container);

  final CrmApiContainer container;

  @override
  Future<Result<List<DimItemDto>>> acciones() =>
      container.catalogRepository.getAcciones();

  @override
  Future<Result<List<DimItemDto>>> tiposContacto() =>
      container.catalogRepository.getTiposContacto();

  @override
  Future<Result<List<DimItemDto>>> grupos() =>
      container.catalogRepository.getGruposEconomicos();

  @override
  Future<Result<List<DimItemDto>>> status() =>
      container.catalogRepository.getStatus();

  @override
  Future<Result<List<DimItemDto>>> statusEspecificos() =>
      container.catalogRepository.getStatusEspecificos();

  @override
  Future<Result<List<StatusAccionTernaDto>>> statusAccionComercial() =>
      container.catalogRepository.getStatusAccionComercial();
}