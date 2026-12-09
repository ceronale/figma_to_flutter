import 'package:crm_api/crm_api.dart';

/// Catálogos dim-* para selects (producto, tipo contacto, grupos).
class CatalogAppRepository {
  CatalogAppRepository(this.container);

  final CrmApiContainer container;

  Future<Result<List<DimItemDto>>> acciones() =>
      container.catalogRepository.getAcciones();

  Future<Result<List<DimItemDto>>> tiposContacto() =>
      container.catalogRepository.getTiposContacto();

  Future<Result<List<DimItemDto>>> grupos() =>
      container.catalogRepository.getGruposEconomicos();

  Future<Result<List<DimItemDto>>> status() =>
      container.catalogRepository.getStatus();

  Future<Result<List<DimItemDto>>> statusEspecificos() =>
      container.catalogRepository.getStatusEspecificos();

  Future<Result<List<StatusAccionTernaDto>>> statusAccionComercial() =>
      container.catalogRepository.getStatusAccionComercial();
}
