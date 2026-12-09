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
    contactType: dto.tipoContacto ?? '',
    idReg: dto.idReg,
    idAccionComerc: dto.idAccionComerc,
    idStatus: dto.idStatus,
    idStatusEsp: dto.idStatusEsp,
    idTipoContacto: dto.idTipoContacto,
  );
}

/// UI → `idStatus` (1–4).
int statusIdFromUi(OpportunityStatus status) => status.apiId;

/// Esp por status (sin acción). Preferir [resolveIdStatusEsp] con idAccion.
int statusEspIdFromUi(OpportunityStatus status, {int? idAccionComerc}) =>
    resolveIdStatusEsp(
      idStatus: statusIdFromUi(status),
      idAccionComerc: idAccionComerc,
    );

/// Body PATCH.
///
/// - Si estatus **y** status esp no cambian: solo meta (coment / contacto /
///   monto) — no fuerza un esp inventado.
/// - Si cambia status o esp: manda terna `idStatus` + `idStatusEsp` (elige el
///   esp de UI si viene; si no, resuelve por `dim-status-accion-comercial`).
FormularioPatchRequest patchFromOpportunity(
  Opportunity o, {
  Opportunity? before,
}) {
  final idStatus = statusIdFromUi(o.status);
  final beforeStatusId = before != null
      ? (before.idStatus ?? statusIdFromUi(before.status))
      : o.idStatus;
  final beforeEsp = before?.idStatusEsp;
  final statusUnchanged = beforeStatusId != null && beforeStatusId == idStatus;
  final espUnchanged =
      beforeEsp != null && o.idStatusEsp != null && beforeEsp == o.idStatusEsp;

  final nomContacto =
      o.companyContact.trim().isEmpty ? null : o.companyContact.trim();
  final coment = o.comments.trim().isEmpty ? null : o.comments.trim();
  final mtoOport =
      o.amountAchieved.trim().isEmpty ? null : o.amountAchieved.trim();

  if (statusUnchanged && (o.idStatusEsp == null || espUnchanged)) {
    return FormularioPatchRequest(
      nomContacto: nomContacto,
      coment: coment,
      mtoOport: mtoOport,
    );
  }

  // Esp de UI solo si el usuario lo cambió, o si solo cambió el esp.
  // Si cambió el status y el esp sigue siendo el anterior, resolver terna.
  final useUiEsp = o.idStatusEsp != null &&
      (statusUnchanged || o.idStatusEsp != beforeEsp);

  return FormularioPatchRequest(
    idStatus: idStatus,
    idStatusEsp: useUiEsp
        ? o.idStatusEsp
        : resolveIdStatusEsp(
            idStatus: idStatus,
            idAccionComerc: o.idAccionComerc,
          ),
    nomContacto: nomContacto,
    coment: coment,
    mtoOport: mtoOport,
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
