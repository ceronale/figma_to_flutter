import 'package:crm_api/crm_api.dart';
import 'package:ui/ui.dart';

import '../data_defaults.dart';

class ResumenSnapshot {
  const ResumenSnapshot({
    required this.kpis,
    required this.funnel,
    required this.columns,
    this.periodoLabel = 'Todas las gestiones',
  });

  final List<(String, String)> kpis;
  final List<FunnelRow> funnel;

  /// Una columna por estatus de `dim-status`.
  final List<FunnelColumn> columns;

  /// Texto UI (ya no es un mes fijo).
  final String periodoLabel;
}

/// Contrato de datos del Resumen (embudo + KPIs).
abstract interface class ResumenDataSource {
  Future<Result<ResumenSnapshot>> load({String? periodo});
}

class ResumenAppRepository implements ResumenDataSource {
  ResumenAppRepository(this.container);

  final CrmApiContainer container;

  /// Sin periodo → toda la data del oficial (API acepta omitir `periodo`).
  ///
  /// Embudo/KPIs se calculan desde gestiones (idStatus) porque el pivote
  /// remoto a veces deja todo en `otrosEstados` si las etiquetas de
  /// `dim-status` no coinciden con "Por Contactar" / "En Proceso" / etc.
  ///
  /// `Oportunidad ($)` = `totalMontoOportunidad` del pivote (suma de
  /// `mtoOport` de las gestiones del oficial).
  @override
  Future<Result<ResumenSnapshot>> load({String? periodo}) async {
    final pivote = await container.oficialApi.getTotalesAccionVsStatus(
      periodo: periodo,
    );
    if (pivote.isError) return Err(pivote.errorOrNull!);

    final gestiones =
        await container.oportunidadesRepository.listAllGestiones();
    if (gestiones.isError) return Err(gestiones.errorOrNull!);

    final piv = pivote.valueOrNull!;
    final total =
        piv.where((e) => e.esTotal).cast<PivoteAccionStatusDto?>().firstWhere(
              (e) => e != null,
              orElse: () => null,
            );

    final rows = gestiones.valueOrNull!;

    // Columnas = etapas (`StatusRules`) sobre los estatus de la BD.
    const stages = [
      StatusStage.apertura,
      StatusStage.gestion,
      StatusStage.logrado,
    ];
    final columns = <FunnelColumn>[
      for (final s in stages) FunnelColumn(id: s.index, label: s.label),
    ];

    final byAccion = <String, Map<int, int>>{};
    final totals = <int, int>{};
    final clientIds = <String>{};
    var gestionesRealizadas = 0;
    var logradoCount = 0;

    for (final dto in rows) {
      final rawAccion = (dto.accionComerc ?? '').trim();
      final accion =
          rawAccion.isEmpty ? DataDefaults.accionLabel : rawAccion;
      final bucket = byAccion.putIfAbsent(accion, () => <int, int>{});
      final idStatus = dto.idStatus;
      final stage = idStatus == null ? null : StatusRules.stageOf(idStatus);
      if (stage != null && stages.contains(stage)) {
        bucket[stage.index] = (bucket[stage.index] ?? 0) + 1;
        totals[stage.index] = (totals[stage.index] ?? 0) + 1;
        if (stage == StatusStage.gestion) gestionesRealizadas++;
        if (stage == StatusStage.logrado) logradoCount++;
      }
      final id = dto.idClte ?? dto.documento;
      if (id != null && id.trim().isNotEmpty) clientIds.add(id.trim());
    }

    final funnel = <FunnelRow>[
      for (final e in byAccion.entries)
        FunnelRow(action: e.key, counts: e.value),
      FunnelRow(action: 'Total', counts: totals, isTotal: true),
    ];
    final monto = total?.totalMontoOportunidad ?? _sumMtoOport(rows);
    final totalClientes =
        total?.totalClientes ?? (clientIds.isEmpty ? 0 : clientIds.length);
    final kpis = <(String, String)>[
      ('Total clientes', '$totalClientes'),
      ('Gestiones realizadas', '$gestionesRealizadas'),
      ('Negocio logrado', '$logradoCount'),
      ('Oportunidad (\$)', '\$${_formatMonto(monto)}'),
    ];

    return Ok(
      ResumenSnapshot(
        kpis: kpis,
        funnel: funnel,
        columns: columns,
        periodoLabel: (periodo != null && periodo.trim().isNotEmpty)
            ? periodo.trim()
            : 'Todas las gestiones',
      ),
    );
  }

  static String _sumMtoOport(List<SeguimientoClienteDto> rows) {
    var sum = 0.0;
    for (final r in rows) {
      final raw = (r.mtoOport ?? '').trim();
      if (raw.isEmpty) continue;
      sum += double.tryParse(raw.replaceAll(',', '')) ?? 0;
    }
    return sum.toString();
  }

  static String _formatMonto(String raw) {
    final n = double.tryParse(raw.replaceAll(',', ''));
    if (n == null) return raw;
    if (n == n.roundToDouble()) return n.toInt().toString();
    return n.toStringAsFixed(2);
  }
}
