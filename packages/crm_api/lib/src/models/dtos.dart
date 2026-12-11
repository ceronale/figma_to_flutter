/// DTOs alineados a OpenAPI sistematica (subset usado por Flutter).
library;

import '../core/json_read.dart';

class DimItemDto {
  const DimItemDto({
    required this.id,
    required this.label,
    this.raw = const {},
  });

  final String id;
  final String label;
  final Map<String, dynamic> raw;

  factory DimItemDto.fromAccion(Map<String, dynamic> json) => DimItemDto(
        id: '${json['idAccionComerc'] ?? json['id'] ?? ''}',
        label: jsonStr(json['accionComerc']) ??
            jsonStr(json['descripAccionComerc']) ??
            jsonStr(json['descripcion']) ??
            '',
        raw: json,
      );

  factory DimItemDto.fromStatus(Map<String, dynamic> json) => DimItemDto(
        id: '${json['idStatus'] ?? json['id'] ?? ''}',
        label: jsonStr(json['descripStatus']) ??
            jsonStr(json['descripcion']) ??
            '',
        raw: json,
      );

  factory DimItemDto.fromTipoContacto(Map<String, dynamic> json) => DimItemDto(
        id: '${json['idTipoContacto'] ?? json['id'] ?? ''}',
        label: jsonStr(json['descripTipoContacto']) ??
            jsonStr(json['tipoContacto']) ??
            jsonStr(json['descripcion']) ??
            '',
        raw: json,
      );

  factory DimItemDto.fromGrupo(Map<String, dynamic> json) => DimItemDto(
        id: jsonStr(json['codGrupo']) ?? '${json['id'] ?? ''}',
        label: jsonStr(json['nomGrupo']) ?? jsonStr(json['descripcion']) ?? '',
        raw: json,
      );

  factory DimItemDto.fromStatusEsp(Map<String, dynamic> json) => DimItemDto(
        id: '${json['idStatusEsp'] ?? json['id'] ?? ''}',
        label: jsonStr(json['descripStatusEsp']) ??
            jsonStr(json['descripcion']) ??
            '',
        raw: json,
      );

  int? get idStatusParent => jsonInt(raw['idStatus']);
}

/// Fila de `GET /dim-status-accion-comercial` (terna válida).
class StatusAccionTernaDto {
  const StatusAccionTernaDto({
    required this.idAccionComerc,
    required this.idStatus,
    required this.idStatusEsp,
  });

  final int idAccionComerc;
  final int idStatus;
  final int idStatusEsp;

  factory StatusAccionTernaDto.fromJson(Map<String, dynamic> json) =>
      StatusAccionTernaDto(
        idAccionComerc: jsonInt(json['idAccionComerc']) ?? 0,
        idStatus: jsonInt(json['idStatus']) ?? 0,
        idStatusEsp: jsonInt(json['idStatusEsp']) ?? 0,
      );
}

class SeguimientoClienteDto {
  const SeguimientoClienteDto({
    this.idReg,
    this.idClte,
    this.nomClte,
    this.codGrupo,
    this.nomGrupo,
    this.descripCodSeg,
    this.documento,
    this.idAccionComerc,
    this.accionComerc,
    this.idStatus,
    this.idStatusEsp,
    this.descripStatus,
    this.descripStatusEsp,
    this.mtoOport,
    this.fchCita,
    this.hhCita,
    this.coment,
    this.fchProc,
    this.idTipoContacto,
    this.tipoContacto,
    this.nomContacto,
    this.nomOficial,
  });

  final int? idReg;
  final String? idClte;
  final String? nomClte;
  final String? codGrupo;
  final String? nomGrupo;
  final String? descripCodSeg;
  final String? documento;
  final int? idAccionComerc;
  final String? accionComerc;
  final int? idStatus;
  final int? idStatusEsp;
  final String? descripStatus;
  final String? descripStatusEsp;
  final String? mtoOport;
  final String? fchCita;
  final String? hhCita;
  final String? coment;
  final String? fchProc;
  final int? idTipoContacto;
  final String? tipoContacto;
  final String? nomContacto;
  final String? nomOficial;

  factory SeguimientoClienteDto.fromJson(Map<String, dynamic> json) =>
      SeguimientoClienteDto(
        idReg: jsonInt(json['idReg']),
        idClte: jsonStr(json['idClte']),
        nomClte: jsonStr(json['nomClte']),
        codGrupo: jsonStr(json['codGrupo']),
        nomGrupo: jsonStr(json['nomGrupo']),
        descripCodSeg: jsonStr(json['descripCodSeg']),
        documento: jsonStr(json['documento']),
        idAccionComerc: jsonInt(json['idAccionComerc']),
        accionComerc: jsonStr(json['accionComerc']) ??
            jsonStr(json['descripAccionComerc']),
        idStatus: jsonInt(json['idStatus']),
        idStatusEsp: jsonInt(json['idStatusEsp']),
        descripStatus: jsonStr(json['descripStatus']),
        descripStatusEsp:
            jsonStr(json['descripStatusEsp']) ?? jsonStr(json['motivo']),
        mtoOport: jsonStr(json['mtoOport']),
        fchCita: jsonStr(json['fchCita']),
        hhCita: jsonStr(json['hhCita']),
        coment: jsonStr(json['coment']),
        fchProc: jsonStr(json['fchProc']),
        idTipoContacto: jsonInt(json['idTipoContacto']),
        tipoContacto: jsonStr(json['tipoContacto']),
        nomContacto: jsonStr(json['nomContacto']),
        nomOficial: jsonStr(json['nomOficial']),
      );
}

class VisitaMensualDto {
  const VisitaMensualDto({
    this.idVisita,
    this.codGrupo,
    this.indicAgenda,
    this.idTipoContacto,
    this.fchHhVisita,
    this.indicVisita,
    this.fchActActualiz,
  });

  final int? idVisita;
  final String? codGrupo;
  final bool? indicAgenda;
  final int? idTipoContacto;
  final String? fchHhVisita;
  final bool? indicVisita;
  final String? fchActActualiz;

  factory VisitaMensualDto.fromJson(Map<String, dynamic> json) =>
      VisitaMensualDto(
        idVisita: jsonInt(json['idVisita']),
        codGrupo: jsonStr(json['codGrupo']),
        indicAgenda: _asBool(json['indicAgenda']),
        idTipoContacto: jsonInt(json['idTipoContacto']),
        fchHhVisita: jsonStr(json['fchHhVisita']),
        indicVisita: _asBool(json['indicVisita']),
        fchActActualiz: jsonStr(json['fchActActualiz']),
      );
}

bool? _asBool(Object? v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
  }
  return null;
}

class FormularioAccionDto {
  const FormularioAccionDto({
    this.idReg,
    this.idClte,
    this.idAccionComerc,
    this.idStatus,
    this.idStatusEsp,
    this.fchCita,
    this.hhCita,
    this.idTipoContacto,
    this.nomContacto,
    this.coment,
    this.mtoOport,
    this.nomOficial,
  });

  final int? idReg;
  final String? idClte;
  final int? idAccionComerc;
  final int? idStatus;
  final int? idStatusEsp;
  final String? fchCita;
  final String? hhCita;
  final int? idTipoContacto;
  final String? nomContacto;
  final String? coment;
  final String? mtoOport;
  final String? nomOficial;

  factory FormularioAccionDto.fromJson(Map<String, dynamic> json) =>
      FormularioAccionDto(
        idReg: jsonInt(json['idReg']),
        idClte: jsonStr(json['idClte']),
        idAccionComerc: jsonInt(json['idAccionComerc']),
        idStatus: jsonInt(json['idStatus']),
        idStatusEsp: jsonInt(json['idStatusEsp']),
        fchCita: jsonStr(json['fchCita']),
        hhCita: jsonStr(json['hhCita']),
        idTipoContacto: jsonInt(json['idTipoContacto']),
        nomContacto: jsonStr(json['nomContacto']),
        coment: jsonStr(json['coment']),
        mtoOport: jsonStr(json['mtoOport']),
        nomOficial: jsonStr(json['nomOficial']),
      );
}

class FormularioPatchRequest {
  const FormularioPatchRequest({
    this.idStatus,
    this.idStatusEsp,
    this.nomContacto,
    this.coment,
    this.mtoOport,
    this.idTipoContacto,
    this.fchCita,
    this.hhCita,
  });

  final int? idStatus;
  final int? idStatusEsp;
  final String? nomContacto;
  final String? coment;
  final String? mtoOport;
  final int? idTipoContacto;
  final String? fchCita;
  final String? hhCita;

  /// Manda solo lo recibido: el esp válido lo decide la UI desde
  /// `dim-status-especificos` / `dim-status-accion-comercial` (la API valida).
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (idStatus != null) map['idStatus'] = idStatus;
    if (idStatusEsp != null) map['idStatusEsp'] = idStatusEsp;
    if (nomContacto != null) map['nomContacto'] = nomContacto;
    if (coment != null) map['coment'] = coment;
    if (mtoOport != null) map['mtoOport'] = mtoOport;
    if (idTipoContacto != null) map['idTipoContacto'] = idTipoContacto;
    if (fchCita != null) map['fchCita'] = fchCita;
    if (hhCita != null) map['hhCita'] = hhCita;
    return map;
  }
}

class ClienteProductoDto {
  const ClienteProductoDto({
    this.idClte,
    this.codTipoProduc,
    this.categProduc,
    this.nomProduc,
    this.mtoLimCdtoOtorg,
    this.mtoLimCdtoUsado,
  });

  final String? idClte;
  final String? codTipoProduc;
  final String? categProduc;
  final String? nomProduc;
  final String? mtoLimCdtoOtorg;
  final String? mtoLimCdtoUsado;

  factory ClienteProductoDto.fromJson(Map<String, dynamic> json) =>
      ClienteProductoDto(
        idClte: jsonStr(json['idClte']),
        codTipoProduc: jsonStr(json['codTipoProduc']),
        categProduc: jsonStr(json['categProduc']),
        nomProduc: jsonStr(json['nomProduc']),
        mtoLimCdtoOtorg: jsonStr(json['mtoLimCdtoOtorg']),
        mtoLimCdtoUsado: jsonStr(json['mtoLimCdtoUsado']),
      );
}

class PosicionDiariaDto {
  const PosicionDiariaDto({
    this.idClte,
    this.codTipoProduc,
    this.balance,
    this.saldoBs,
    this.saldoUsd,
    this.fchUltActualiz,
  });

  final String? idClte;
  final String? codTipoProduc;
  final String? balance;
  final String? saldoBs;
  final String? saldoUsd;
  final String? fchUltActualiz;

  factory PosicionDiariaDto.fromJson(Map<String, dynamic> json) =>
      PosicionDiariaDto(
        idClte: jsonStr(json['idClte']),
        codTipoProduc: jsonStr(json['codTipoProduc']),
        balance: jsonStr(json['balance']),
        saldoBs: jsonStr(json['saldoBs']),
        saldoUsd: jsonStr(json['saldoUsd']),
        fchUltActualiz: jsonStr(json['fchUltActualiz']),
      );
}

class ClienteContactoDto {
  const ClienteContactoDto({
    this.idClte,
    this.nomRelac,
    this.tipoContacto,
    this.categContacto,
    this.categContactoDet,
    this.tipoRel,
  });

  final String? idClte;
  final String? nomRelac;
  final String? tipoContacto;
  final String? categContacto;
  final String? categContactoDet;
  final String? tipoRel;

  factory ClienteContactoDto.fromJson(Map<String, dynamic> json) =>
      ClienteContactoDto(
        idClte: jsonStr(json['idClte']),
        nomRelac: jsonStr(json['nomRelac']),
        tipoContacto: jsonStr(json['tipoContacto']),
        categContacto: jsonStr(json['categContacto']),
        categContactoDet: jsonStr(json['categContactoDet']),
        tipoRel: jsonStr(json['tipoRel']),
      );
}

class ClienteResumenDto {
  const ClienteResumenDto({
    this.idClte,
    this.nomClte,
    this.codGrupo,
    this.descripCodSeg,
    this.descripCodSubseg,
    this.descripRegion,
  });

  final String? idClte;
  final String? nomClte;
  final String? codGrupo;
  final String? descripCodSeg;
  final String? descripCodSubseg;
  final String? descripRegion;

  factory ClienteResumenDto.fromJson(Map<String, dynamic> json) =>
      ClienteResumenDto(
        idClte: jsonStr(json['idClte']),
        nomClte: jsonStr(json['nomClte']),
        codGrupo: jsonStr(json['codGrupo']),
        descripCodSeg: jsonStr(json['descripCodSeg']),
        descripCodSubseg: jsonStr(json['descripCodSubseg']),
        descripRegion: jsonStr(json['descripRegion']),
      );
}

class RegistroProspectoRequest {
  const RegistroProspectoRequest({
    required this.idClte,
    required this.idAccionComerc,
    this.nomClte,
    this.codGrupo,
    this.nomContacto,
    this.coment,
    this.mtoOport,
    this.fchCita,
    this.hhCita,
    this.idTipoContacto,
  });

  final String idClte;
  final int idAccionComerc;
  final String? nomClte;
  final String? codGrupo;
  final String? nomContacto;
  final String? coment;
  final String? mtoOport;
  final String? fchCita;
  final String? hhCita;
  final int? idTipoContacto;

  Map<String, dynamic> toJson() => {
        'idClte': idClte,
        'idAccionComerc': idAccionComerc,
        if (nomClte != null) 'nomClte': nomClte,
        if (codGrupo != null) 'codGrupo': codGrupo,
        if (nomContacto != null) 'nomContacto': nomContacto,
        if (coment != null) 'coment': coment,
        if (mtoOport != null) 'mtoOport': mtoOport,
        if (fchCita != null) 'fchCita': fchCita,
        if (hhCita != null) 'hhCita': hhCita,
        if (idTipoContacto != null) 'idTipoContacto': idTipoContacto,
      };
}

class RegistroProspectoResult {
  const RegistroProspectoResult({
    required this.clienteExistia,
    required this.idReg,
    required this.idClte,
    required this.nomClte,
    required this.idStatus,
    this.descripStatus,
  });

  final bool clienteExistia;
  final int idReg;
  final String idClte;
  final String nomClte;
  final int idStatus;
  final String? descripStatus;

  factory RegistroProspectoResult.fromJson(Map<String, dynamic> json) =>
      RegistroProspectoResult(
        clienteExistia: (jsonBool(json['clienteExistia']) ?? false),
        idReg: (jsonInt(json['idReg']) ?? 0),
        idClte: (jsonStr(json['idClte']) ?? ''),
        nomClte: jsonStr(json['nomClte']) ?? '',
        idStatus: (jsonInt(json['idStatus']) ?? 0),
        descripStatus: jsonStr(json['descripStatus']),
      );
}
