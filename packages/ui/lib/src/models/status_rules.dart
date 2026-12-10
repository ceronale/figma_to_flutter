/// Etapas de negocio sobre los estatus de la base de datos.
enum StatusStage {
  apertura('Captación'),
  gestion('En gestión'),
  logrado('Negocio logrado'),
  perdido('No logrado');

  const StatusStage(this.label);
  final String label;
}

/// Tono de color del chip (se resuelve a tokens en `StatusChip`).
///
/// [predeterminado] es el color de respaldo para estatus nuevos que aún no
/// están configurados en [StatusRules].
enum StatusTone {
  prospecto,
  analisis,
  negociacion,
  noLogrado,
  logrado,
  predeterminado,
}

/// Configuración local de un estatus: etapa y color.
class StatusRule {
  const StatusRule(this.stage, this.tone);

  final StatusStage stage;
  final StatusTone tone;
}

/// ÚNICO lugar con configuración local sobre los estatus.
///
/// Los ids y nombres (`idStatus`, `descripStatus`) siempre vienen de la base
/// de datos. Aquí solo se asigna etapa y color por `idStatus`. Un estatus
/// nuevo que no esté aquí sigue apareciendo con su nombre de la BD, cuenta
/// como activo y usa [StatusTone.predeterminado] hasta que se configure.
abstract final class StatusRules {
  static const _rules = <int, StatusRule>{
    1: StatusRule(StatusStage.apertura, StatusTone.prospecto),
    4: StatusRule(StatusStage.gestion, StatusTone.analisis),
    5: StatusRule(StatusStage.gestion, StatusTone.negociacion),
    6: StatusRule(StatusStage.perdido, StatusTone.noLogrado),
    7: StatusRule(StatusStage.logrado, StatusTone.logrado),
  };

  /// idStatusEsp (`dim-status-especificos`) que implica agendar una visita:
  /// "Agendado por visitar". Al elegirlo la gestión pide fecha y hora.
  static const visitScheduledEspId = 401;

  /// `null` si el estatus no está configurado.
  static StatusStage? stageOf(int idStatus) => _rules[idStatus]?.stage;

  static StatusTone toneOf(int idStatus) =>
      _rules[idStatus]?.tone ?? StatusTone.predeterminado;
}
