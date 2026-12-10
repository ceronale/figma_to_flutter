/// Data layer for sistematica CRM API.
///
/// Layers (Flutter guide):
/// - Services (`ApiClient`, `*Api`) — HTTP only
/// - Repositories — source of truth + cache
/// - UI / ViewModels consume repositories via [CrmApiContainer]
library;

export 'src/config/api_config.dart';
export 'src/config/session.dart';
export 'src/core/api_exception.dart';
export 'src/core/fetch_all_pages.dart';
export 'src/core/page_query.dart';
export 'src/core/result.dart';
export 'src/crm_api_client_factory.dart';
export 'src/models/dtos.dart';
export 'src/models/envelope.dart';
export 'src/models/oficial_dto.dart';
export 'src/models/totales_dto.dart';
export 'src/repositories/agenda_repository.dart';
export 'src/repositories/catalog_repository.dart';
export 'src/repositories/cliente_repository.dart';
export 'src/repositories/formulario_repository.dart';
export 'src/repositories/oportunidades_repository.dart';
export 'src/services/agenda_api.dart';
export 'src/services/api_client.dart';
export 'src/services/catalog_api.dart';
export 'src/services/cliente_api.dart';
export 'src/services/formulario_api.dart';
export 'src/services/oficial_api.dart';
