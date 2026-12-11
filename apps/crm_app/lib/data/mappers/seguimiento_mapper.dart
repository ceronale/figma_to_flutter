import 'package:crm_api/crm_api.dart';
import 'package:ui/ui.dart';

/// Maps sistematica DTOs → UI [Opportunity].
///
/// Estatus: siempre de la base de datos (`idStatus` + `descripStatus`).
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
    comments: dto.coment ?? '',
    companyContact: dto.nomContacto ?? '',
    contactType: dto.tipoContacto ?? '',
    idReg: dto.idReg,
    idAccionComerc: dto.idAccionComerc,
    idStatus: dto.idStatus,
    idStatusEsp: dto.idStatusEsp,
    statusEspLabel: (dto.descripStatusEsp ?? '').trim(),
    idTipoContacto: dto.idTipoContacto,
  );
}

/// Body PATCH.
///
/// - Si estatus **y** status esp no cambian: solo meta (coment / contacto /
///   monto).
/// - Si cambia status o esp: manda `idStatus` + `idStatusEsp` tal como los
///   eligió la UI (desde `dim-status-especificos`); la API valida la terna.
FormularioPatchRequest patchFromOpportunity(
  Opportunity o, {
  Opportunity? before,
}) {
  final idStatus = o.status.id;
  final beforeStatusId = before != null ? before.status.id : o.idStatus;
  final beforeEsp = before?.idStatusEsp;
  final statusUnchanged = beforeStatusId != null && beforeStatusId == idStatus;
  final espUnchanged =
      beforeEsp != null && o.idStatusEsp != null && beforeEsp == o.idStatusEsp;

  final nomContacto =
      o.companyContact.trim().isEmpty ? null : o.companyContact.trim();
  final coment = o.comments.trim().isEmpty ? null : o.comments.trim();
  // La API espera el monto como texto decimal con punto ("100.50"): "12,5"
  // se convierte; si no se puede interpretar se envía tal cual y la API valida.
  final mtoOport = o.amountAchieved.trim().isEmpty
      ? null
      : (AppInput.normalizeAmount(o.amountAchieved) ?? o.amountAchieved.trim());

  // Sin [before], o si status+esp no cambiaron: solo meta.
  if (statusUnchanged &&
      (before == null || o.idStatusEsp == null || espUnchanged)) {
    return FormularioPatchRequest(
      nomContacto: nomContacto,
      coment: coment,
      mtoOport: mtoOport,
    );
  }

  return FormularioPatchRequest(
    idStatus: idStatus,
    idStatusEsp: o.idStatusEsp,
    nomContacto: nomContacto,
    coment: coment,
    mtoOport: mtoOport,
  );
}

/// Estatus de la gestión: id + label que manda la API (sin tabla local).
OpportunityStatus statusFromApi({int? idStatus, String? label}) {
  return OpportunityStatus(
    id: idStatus ?? 0,
    label: (label ?? '').trim(),
  );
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
