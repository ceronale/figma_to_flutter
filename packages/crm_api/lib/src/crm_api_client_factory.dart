import 'services/agenda_api.dart';
import 'services/api_client.dart';
import 'services/catalog_api.dart';
import 'services/cliente_api.dart';
import 'services/formulario_api.dart';
import 'services/oficial_api.dart';
import 'config/api_config.dart';
import 'repositories/agenda_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/cliente_repository.dart';
import 'repositories/formulario_repository.dart';
import 'repositories/oportunidades_repository.dart';

/// Composition root — wire once in `main()` / tests.
class CrmApiContainer {
  CrmApiContainer(this.config, {ApiClient? client})
      : apiClient = client ?? ApiClient(config: config) {
    catalogApi = CatalogApi(apiClient);
    oficialApi = OficialApi(apiClient);
    agendaApi = AgendaApi(apiClient);
    formularioApi = FormularioApi(apiClient);
    clienteApi = ClienteApi(apiClient);
    catalogRepository = CatalogRepository(api: catalogApi);
    oportunidadesRepository = OportunidadesRepository(api: oficialApi);
    agendaRepository = AgendaRepository(api: agendaApi);
    formularioRepository = FormularioRepository(api: formularioApi);
    clienteRepository = ClienteRepository(api: clienteApi);
  }

  factory CrmApiContainer.fromEnvironment() =>
      CrmApiContainer(ApiConfig.fromEnvironment());

  final ApiConfig config;
  final ApiClient apiClient;

  late final CatalogApi catalogApi;
  late final OficialApi oficialApi;
  late final AgendaApi agendaApi;
  late final FormularioApi formularioApi;
  late final ClienteApi clienteApi;

  late final CatalogRepository catalogRepository;
  late final OportunidadesRepository oportunidadesRepository;
  late final AgendaRepository agendaRepository;
  late final FormularioRepository formularioRepository;
  late final ClienteRepository clienteRepository;

  void dispose() => apiClient.close();
}
