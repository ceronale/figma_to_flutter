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
        carnetOficial: json['carnetOficial'] as String?,
        periodo: json['periodo'] as String?,
        totalClientesCartera:
            (json['totalClientesCartera'] as num?)?.toInt() ?? 0,
        totalAccionesPeriodo:
            (json['totalAccionesPeriodo'] as num?)?.toInt() ?? 0,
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
        id: (json['id'] as num?)?.toInt() ?? 0,
        descripcion: (json['descripcion'] as String?) ?? '',
        total: (json['total'] as num?)?.toInt() ?? 0,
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
        accionComerc: json['accionComerc'] as String?,
        esTotal: json['esTotal'] as bool? ?? false,
        porContactarRegistros:
            (json['porContactarRegistros'] as num?)?.toInt() ?? 0,
        enProcesoRegistros: (json['enProcesoRegistros'] as num?)?.toInt() ?? 0,
        negocioLogradoClientes:
            (json['negocioLogradoClientes'] as num?)?.toInt() ?? 0,
        totalRegistros: (json['totalRegistros'] as num?)?.toInt() ?? 0,
        totalClientes: (json['totalClientes'] as num?)?.toInt() ?? 0,
        totalOportunidad: json['totalOportunidad']?.toString() ?? '0',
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
        accionComerc: json['accionComerc'] as String?,
        esTotal: json['esTotal'] as bool? ?? false,
        porContactar: (json['porContactar'] as num?)?.toInt() ?? 0,
        enProceso: (json['enProceso'] as num?)?.toInt() ?? 0,
        negocioLogrado: (json['negocioLogrado'] as num?)?.toInt() ?? 0,
        completado: (json['completado'] as num?)?.toInt() ?? 0,
        totalRegistros: (json['totalRegistros'] as num?)?.toInt() ?? 0,
        totalClientes: (json['totalClientes'] as num?)?.toInt() ?? 0,
        totalMontoOportunidad:
            json['totalMontoOportunidad']?.toString() ?? '0',
      );
}
