/// DTOs alineados a OpenAPI sistematica (subset usado por Flutter).
library;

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
        label: (json['accionComerc'] as String?) ??
            (json['descripAccionComerc'] as String?) ??
            (json['descripcion'] as String?) ??
            '',
        raw: json,
      );

  factory DimItemDto.fromStatus(Map<String, dynamic> json) => DimItemDto(
        id: '${json['idStatus'] ?? json['id'] ?? ''}',
        label: (json['descripStatus'] as String?) ??
            (json['descripcion'] as String?) ??
            '',
        raw: json,
      );

  factory DimItemDto.fromTipoContacto(Map<String, dynamic> json) => DimItemDto(
        id: '${json['idTipoContacto'] ?? json['id'] ?? ''}',
        label: (json['descripTipoContacto'] as String?) ??
            (json['tipoContacto'] as String?) ??
            (json['descripcion'] as String?) ??
            '',
        raw: json,
      );

  factory DimItemDto.fromGrupo(Map<String, dynamic> json) => DimItemDto(
        id: (json['codGrupo'] as String?) ?? '${json['id'] ?? ''}',
        label: (json['nomGrupo'] as String?) ??
            (json['descripcion'] as String?) ??
            '',
        raw: json,
      );

  factory DimItemDto.fromStatusEsp(Map<String, dynamic> json) => DimItemDto(
        id: '${json['idStatusEsp'] ?? json['id'] ?? ''}',
        label: (json['descripStatusEsp'] as String?) ??
            (json['descripcion'] as String?) ??
            '',
        raw: json,
      );

  int? get idStatusParent => (raw['idStatus'] as num?)?.toInt();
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
        idAccionComerc: (json['idAccionComerc'] as num?)?.toInt() ?? 0,
        idStatus: (json['idStatus'] as num?)?.toInt() ?? 0,
        idStatusEsp: (json['idStatusEsp'] as num?)?.toInt() ?? 0,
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
        idReg: (json['idReg'] as num?)?.toInt(),
        idClte: json['idClte'] as String?,
        nomClte: json['nomClte'] as String?,
        codGrupo: json['codGrupo'] as String?,
        nomGrupo: json['nomGrupo'] as String?,
        descripCodSeg: json['descripCodSeg'] as String?,
        documento: json['documento'] as String?,
        idAccionComerc: (json['idAccionComerc'] as num?)?.toInt(),
        accionComerc: (json['accionComerc'] as String?) ??
            (json['descripAccionComerc'] as String?),
        idStatus: (json['idStatus'] as num?)?.toInt(),
        idStatusEsp: (json['idStatusEsp'] as num?)?.toInt(),
        descripStatus: json['descripStatus'] as String?,
        descripStatusEsp: (json['descripStatusEsp'] as String?) ??
            (json['motivo'] as String?),
        mtoOport: json['mtoOport']?.toString(),
        fchCita: json['fchCita'] as String?,
        hhCita: json['hhCita'] as String?,
        coment: json['coment'] as String?,
        fchProc: json['fchProc'] as String?,
        idTipoContacto: (json['idTipoContacto'] as num?)?.toInt(),
        tipoContacto: json['tipoContacto'] as String?,
        nomContacto: json['nomContacto'] as String?,
        nomOficial: json['nomOficial'] as String?,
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
        idVisita: (json['idVisita'] as num?)?.toInt(),
        codGrupo: json['codGrupo'] as String?,
        indicAgenda: _asBool(json['indicAgenda']),
        idTipoContacto: (json['idTipoContacto'] as num?)?.toInt(),
        fchHhVisita: json['fchHhVisita'] as String?,
        indicVisita: _asBool(json['indicVisita']),
        fchActActualiz: json['fchActActualiz'] as String?,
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
        idReg: (json['idReg'] as num?)?.toInt(),
        idClte: json['idClte'] as String?,
        idAccionComerc: (json['idAccionComerc'] as num?)?.toInt(),
        idStatus: (json['idStatus'] as num?)?.toInt(),
        idStatusEsp: (json['idStatusEsp'] as num?)?.toInt(),
        fchCita: json['fchCita'] as String?,
        hhCita: json['hhCita'] as String?,
        idTipoContacto: (json['idTipoContacto'] as num?)?.toInt(),
        nomContacto: json['nomContacto'] as String?,
        coment: json['coment'] as String?,
        mtoOport: json['mtoOport']?.toString(),
        nomOficial: json['nomOficial'] as String?,
      );
}

/// Fallback por `idStatus` (`dim-status-especificos`).
/// Preferir [resolveIdStatusEsp] con `idAccionComerc` (ternas reales).
int defaultIdStatusEsp(int idStatus) => switch (idStatus) {
      1 => 101,
      2 => 201,
      3 => 301,
      // Legado idStatus 4 (Completado/Cancelado) → Por Contactar.
      4 => 101,
      _ => idStatus,
    };

/// Ternás vigentes en `GET /dim-status-accion-comercial` (DESA).
/// La API valida (idAccionComerc + idStatus + idStatusEsp); un esp genérico no basta.
int resolveIdStatusEsp({
  required int idStatus,
  int? idAccionComerc,
}) {
  const ternas = <(int, int), int>{
    (1, 1): 101,
    (1, 2): 201,
    (2, 2): 202,
    (3, 3): 301,
  };
  if (idAccionComerc != null) {
    final hit = ternas[(idAccionComerc, idStatus)];
    if (hit != null) return hit;
  }
  return defaultIdStatusEsp(idStatus);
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

  /// Siempre incluye `idStatusEsp` si hay `idStatus` (sin esp la API responde 422).
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (idStatus != null) {
      map['idStatus'] = idStatus;
      map['idStatusEsp'] = idStatusEsp ?? defaultIdStatusEsp(idStatus!);
    } else if (idStatusEsp != null) {
      map['idStatusEsp'] = idStatusEsp;
    }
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
        idClte: json['idClte'] as String?,
        codTipoProduc: json['codTipoProduc'] as String?,
        categProduc: json['categProduc'] as String?,
        nomProduc: json['nomProduc'] as String?,
        mtoLimCdtoOtorg: json['mtoLimCdtoOtorg']?.toString(),
        mtoLimCdtoUsado: json['mtoLimCdtoUsado']?.toString(),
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
        idClte: json['idClte'] as String?,
        codTipoProduc: json['codTipoProduc'] as String?,
        balance: json['balance'] as String?,
        saldoBs: json['saldoBs']?.toString(),
        saldoUsd: json['saldoUsd']?.toString(),
        fchUltActualiz: json['fchUltActualiz']?.toString(),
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
        idClte: json['idClte'] as String?,
        nomRelac: json['nomRelac'] as String?,
        tipoContacto: json['tipoContacto'] as String?,
        categContacto: json['categContacto'] as String?,
        categContactoDet: json['categContactoDet']?.toString(),
        tipoRel: json['tipoRel'] as String?,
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
        idClte: json['idClte'] as String?,
        nomClte: json['nomClte'] as String?,
        codGrupo: json['codGrupo'] as String?,
        descripCodSeg: json['descripCodSeg'] as String?,
        descripCodSubseg: json['descripCodSubseg'] as String?,
        descripRegion: json['descripRegion'] as String?,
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
        clienteExistia: json['clienteExistia'] as bool? ?? false,
        idReg: (json['idReg'] as num).toInt(),
        idClte: json['idClte'] as String,
        nomClte: json['nomClte'] as String? ?? '',
        idStatus: (json['idStatus'] as num).toInt(),
        descripStatus: json['descripStatus'] as String?,
      );
}
