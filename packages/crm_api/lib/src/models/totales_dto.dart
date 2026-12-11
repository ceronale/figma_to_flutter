import '../core/json_read.dart';

class TotalesOficialDto {
  const TotalesOficialDto({
    this.carnetOficial,
    this.periodo,
    this.totalClientesCartera = 0,
    this.totalAccionesPeriodo = 0,
    this.porStatus = const [],
  });

  final String? carnetOficial;
  final String? periodo;
  final int totalClientesCartera;
  final int totalAccionesPeriodo;
  final List<ConteoAgrupadoDto> porStatus;

  factory TotalesOficialDto.fromJson(Map<String, dynamic> json) =>
      TotalesOficialDto(
        carnetOficial: jsonStr(json['carnetOficial']),
        periodo: jsonStr(json['periodo']),
        totalClientesCartera: jsonInt(json['totalClientesCartera']) ?? 0,
        totalAccionesPeriodo: jsonInt(json['totalAccionesPeriodo']) ?? 0,
        porStatus: [
          for (final e in (json['porStatus'] as List? ?? const []))
            if (e is Map<String, dynamic>) ConteoAgrupadoDto.fromJson(e),
        ],
      );

  int statusTotal(int id) {
    for (final s in porStatus) {
      if (s.id == id) return s.total;
    }
    return 0;
  }
}

class ConteoAgrupadoDto {
  const ConteoAgrupadoDto({
    required this.id,
    required this.descripcion,
    required this.total,
  });

  final int id;
  final String descripcion;
  final int total;

  factory ConteoAgrupadoDto.fromJson(Map<String, dynamic> json) =>
      ConteoAgrupadoDto(
        id: jsonInt(json['id']) ?? 0,
        descripcion: jsonStr(json['descripcion']) ?? '',
        total: jsonInt(json['total']) ?? 0,
      );
}

class PivoteAccionDto {
  const PivoteAccionDto({
    this.accionComerc,
    this.esTotal = false,
    this.porContactarRegistros = 0,
    this.enProcesoRegistros = 0,
    this.negocioLogradoClientes = 0,
    this.totalRegistros = 0,
    this.totalClientes = 0,
    this.totalOportunidad = '0',
  });

  final String? accionComerc;
  final bool esTotal;
  final int porContactarRegistros;
  final int enProcesoRegistros;
  final int negocioLogradoClientes;
  final int totalRegistros;
  final int totalClientes;
  final String totalOportunidad;

  factory PivoteAccionDto.fromJson(Map<String, dynamic> json) =>
      PivoteAccionDto(
        accionComerc: jsonStr(json['accionComerc']),
        esTotal: (jsonBool(json['esTotal']) ?? false),
        porContactarRegistros: jsonInt(json['porContactarRegistros']) ?? 0,
        enProcesoRegistros: jsonInt(json['enProcesoRegistros']) ?? 0,
        negocioLogradoClientes: jsonInt(json['negocioLogradoClientes']) ?? 0,
        totalRegistros: jsonInt(json['totalRegistros']) ?? 0,
        totalClientes: jsonInt(json['totalClientes']) ?? 0,
        totalOportunidad: jsonStr(json['totalOportunidad']) ?? '0',
      );
}

/// `GET …/totales-accion-vs-status` — conteos homogéneos (registros) por status.
class PivoteAccionStatusDto {
  const PivoteAccionStatusDto({
    this.accionComerc,
    this.esTotal = false,
    this.porContactar = 0,
    this.enProceso = 0,
    this.negocioLogrado = 0,
    this.completado = 0,
    this.totalRegistros = 0,
    this.totalClientes = 0,
    this.totalMontoOportunidad = '0',
  });

  final String? accionComerc;
  final bool esTotal;
  final int porContactar;
  final int enProceso;
  final int negocioLogrado;
  final int completado;
  final int totalRegistros;
  final int totalClientes;
  final String totalMontoOportunidad;

  factory PivoteAccionStatusDto.fromJson(Map<String, dynamic> json) =>
      PivoteAccionStatusDto(
        accionComerc: jsonStr(json['accionComerc']),
        esTotal: (jsonBool(json['esTotal']) ?? false),
        porContactar: jsonInt(json['porContactar']) ?? 0,
        enProceso: jsonInt(json['enProceso']) ?? 0,
        negocioLogrado: jsonInt(json['negocioLogrado']) ?? 0,
        completado: jsonInt(json['completado']) ?? 0,
        totalRegistros: jsonInt(json['totalRegistros']) ?? 0,
        totalClientes: jsonInt(json['totalClientes']) ?? 0,
        totalMontoOportunidad: jsonStr(json['totalMontoOportunidad']) ?? '0',
      );
}
