import 'package:crm_api/crm_api.dart';
import 'package:ui/ui.dart';

/// Maps sistematica DTOs → UI [Opportunity].
///
/// IDs de producto: 1 Por Contactar, 2 En Proceso, 3 Negocio Logrado.
/// idStatus 4 (Completado/Cancelado) se muestra como Por Contactar.
Opportunity opportunityFromSeguimiento(SeguimientoClienteDto dto) {
  return Opportunity(
    campaignDate: _dateLabel(dto.fchProc) ?? _dateLabel(dto.fchCita) ?? '',
    clientName: dto.nomClte ?? '',
    clientId: dto.idClte ?? dto.documento ?? '',
    product: dto.accionComerc ?? '',
    status: statusFromApi(
      idStatus: dto.idStatus,
      label: dto.descripStatus,
    ),
    sector: dto.descripCodSeg ?? '',
    economicGroup: dto.nomGrupo ?? dto.codGrupo ?? '',
    lastManagementDate: _dateLabel(dto.fchProc) ?? '',
    amountAchieved: dto.mtoOport ?? '',
    comments: dto.coment ?? dto.descripStatusEsp ?? '',
    companyContact: dto.nomContacto ?? '',
    contactCategory: dto.tipoContacto ?? '',
    idReg: dto.idReg,
    idAccionComerc: dto.idAccionComerc,
    idStatus: dto.idStatus,
    idStatusEsp: dto.idStatusEsp,
  );
}

/// UI → `idStatus` (1–4).
int statusIdFromUi(OpportunityStatus status) => switch (status) {
      OpportunityStatus.prospecto => 1,
      OpportunityStatus.enAnalisis => 2,
      OpportunityStatus.negociacion => 2, // legacy → En Proceso
      OpportunityStatus.logrado => 3,
      OpportunityStatus.noLogrado => 4,
    };

/// Esp por defecto (`dim-status-especificos`: 101 / 201 / 301).
int statusEspIdFromUi(OpportunityStatus status) => switch (status) {
      OpportunityStatus.prospecto => 101,
      OpportunityStatus.enAnalisis => 201,
      OpportunityStatus.negociacion => 201,
      OpportunityStatus.logrado => 301,
      // Legado Completado → Por Contactar.
      OpportunityStatus.noLogrado => 101,
    };

/// Body PATCH: reusa `idStatusEsp` solo si el `idStatus` del registro
/// **existe** y no cambió. Si `idStatus` venía null o el usuario cambió el
/// estatus, manda el esp de la terna (evita 422 con esp viejo incompatible).
FormularioPatchRequest patchFromOpportunity(Opportunity o) {
  final idStatus = statusIdFromUi(o.status);
  final statusUnchanged = o.idStatus != null && o.idStatus == idStatus;
  final idStatusEsp = (statusUnchanged && o.idStatusEsp != null)
      ? o.idStatusEsp
      : statusEspIdFromUi(o.status);
  return FormularioPatchRequest(
    idStatus: idStatus,
    idStatusEsp: idStatusEsp,
    nomContacto:
        o.companyContact.trim().isEmpty ? null : o.companyContact.trim(),
    coment: o.comments.trim().isEmpty ? null : o.comments.trim(),
    mtoOport: o.amountAchieved.trim().isEmpty ? null : o.amountAchieved.trim(),
  );
}

OpportunityStatus statusFromApi({int? idStatus, String? label}) {
  switch (idStatus) {
    case 1:
      return OpportunityStatus.prospecto; // Por Contactar / Abierto
    case 2:
      return OpportunityStatus.enAnalisis; // En Proceso
    case 3:
      return OpportunityStatus.logrado; // Negocio Logrado / Cerrado
    case 4:
      // Completado o Cancelado → tratar como Por Contactar (pedido producto).
      return OpportunityStatus.prospecto;
  }
  return statusFromDescrip(label);
}

OpportunityStatus statusFromDescrip(String? label) {
  final s = (label ?? '').toLowerCase();
  if (s.contains('complet') || s.contains('cancel')) {
    return OpportunityStatus.prospecto;
  }
  if (s.contains('negocio logrado') ||
      (s.contains('logrado') && !s.contains('no')) ||
      s.contains('cerrado')) {
    return OpportunityStatus.logrado;
  }
  if (s.contains('proceso') ||
      s.contains('anális') ||
      s.contains('analisis')) {
    return OpportunityStatus.enAnalisis;
  }
  if (s.contains('contactar') ||
      s.contains('prospect') ||
      s.contains('abierto') ||
      s.contains('captac')) {
    return OpportunityStatus.prospecto;
  }
  return OpportunityStatus.prospecto;
}

String? _dateLabel(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  // API may send yyyy-MM-dd → show dd/MM/yyyy for table parity.
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw);
  if (m != null) return '${m[3]}/${m[2]}/${m[1]}';
  return raw;
}

/// Cédula/RIF → idClte API (`J301112223`, sin guiones/puntos).
String normalizeIdClteForApi(String raw) =>
    normalizeClientId(raw).toUpperCase();

RegistroProspectoRequest prospectRequestFromDraft({
  required String clientId,
  required String clientName,
  required int idAccionComerc,
  required String contactName,
  String? comments,
  int? idTipoContacto,
  String? codGrupo,
}) {
  return RegistroProspectoRequest(
    idClte: normalizeIdClteForApi(clientId),
    nomClte: clientName.trim(),
    idAccionComerc: idAccionComerc,
    nomContacto: contactName.trim(),
    coment: comments,
    idTipoContacto: idTipoContacto,
    codGrupo: codGrupo,
  );
}
