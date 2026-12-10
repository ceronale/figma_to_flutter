import 'package:crm_api/crm_api.dart';
import 'package:flutter/foundation.dart';

import '../core/feedback/feedback_sink.dart';
import 'repositories/agenda_app_repository.dart';
import 'repositories/catalog_app_repository.dart';
import 'repositories/oportunidades_app_repository.dart';
import 'repositories/resumen_app_repository.dart';

/// Dependencias de datos de la app (se crean una sola vez).
///
/// Los ViewModels dependen de los contratos (*DataSource), no de la API:
/// en producción son los *AppRepository; en tests, repositorios falsos.
class AppDependencies {
  const AppDependencies({
    required this.oportunidades,
    required this.agenda,
    required this.resumen,
    required this.catalog,
    required this.session,
    this.feedback = const SilentFeedbackSink(),
    this.onSignOut,
  });

  /// Cableado de producción sobre el contenedor de crm_api.
  factory AppDependencies.fromContainer(
    CrmApiContainer container, {
    FeedbackSink feedback = const SilentFeedbackSink(),
    VoidCallback? onSignOut,
  }) =>
      AppDependencies(
        oportunidades: OportunidadesAppRepository(container: container),
        agenda: AgendaAppRepository(container),
        resumen: ResumenAppRepository(container),
        catalog: CatalogAppRepository(container),
        session: container.session,
        feedback: feedback,
        onSignOut: onSignOut,
      );

  final OportunidadesDataSource oportunidades;
  final AgendaDataSource agenda;
  final ResumenDataSource resumen;
  final CatalogDataSource catalog;
  final SessionProvider session;

  /// Avisos al usuario (toasts) que disparan los ViewModels.
  final FeedbackSink feedback;

  /// Cierra la sesión del oficial (null = sin login, p. ej. tests).
  final VoidCallback? onSignOut;
}
