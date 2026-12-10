/// Textos de éxito y avisos de la app (un solo lugar; los errores salen de la
/// API vía `ApiErrorPresenter`).
abstract final class FeedbackMessages {
  static const prospectCreatedTitle = 'Prospecto creado';
  static String prospectCreated(String clientName) => clientName.trim().isEmpty
      ? 'Se añadió a Negocios activos.'
      : '${clientName.trim()} se añadió a Negocios activos.';

  static const managementSavedTitle = 'Gestión actualizada';
  static const managementSaved = 'Los cambios se guardaron correctamente.';

  static String managementSavedWithVisit(String when) =>
      'Los cambios se guardaron y la visita quedó agendada el $when.';
  static const visitFailedTitle = 'Gestión guardada, visita pendiente';
  static const visitFailed =
      'La gestión se guardó, pero no se pudo agendar la visita en el calendario.';
  static const visitNoGroupTitle = 'No se puede agendar';
  static const visitNoGroup =
      'El cliente no tiene grupo económico asignado, así que no se puede crear la visita en la Agenda.';
  static String visitSlotTaken(String hour) =>
      'Ya hay una cita a las $hour. Elige otra hora.';
  static const visitSlotTakenTitle = 'Horario ocupado';

  static const bulkSavedTitle = 'Gestión masiva guardada';
  static String bulkSaved(int count) => count == 1
      ? 'Se actualizó 1 gestión.'
      : 'Se actualizaron $count gestiones.';

  static const eventCreatedTitle = 'Cita agendada';
  static const eventUpdatedTitle = 'Cita actualizada';
  static const eventMovedTitle = 'Cita movida';

  static const massCreatedTitle = 'Citas agendadas';
  static String massCreated(int count) =>
      count == 1 ? 'Se agendó 1 cita.' : 'Se agendaron $count citas.';

  static const catalogsPartial =
      'Algunas listas (filtros y selecciones) no se pudieron cargar. '
      'Puedes seguir, pero algunas opciones pueden faltar.';
  static const catalogsPartialTitle = 'Listas incompletas';

  static const detailLoadFailed =
      'No se pudo cargar el detalle completo del cliente.';
  static const refreshFailed =
      'No se pudo actualizar la lista. Se muestran los datos anteriores.';
}
