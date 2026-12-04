import 'package:crm_api/crm_api.dart';
import 'package:ui/ui.dart';

import '../mappers/seguimiento_mapper.dart';

class ResumenSnapshot {
  const ResumenSnapshot({
    required this.kpis,
    required this.funnel,
    this.periodoLabel = 'Todas las gestiones',
  });

  final List<(String, String)> kpis;
  final List<FunnelRow> funnel;

  /// Texto UI (ya no es un mes fijo).
  final String periodoLabel;
}

class ResumenAppRepository {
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
  Future<Result<ResumenSnapshot>> load({String? periodo}) async {
    final pivote = await container.oficialApi.getTotalesAccionVsStatus(
      periodo: periodo,
    );
    if (pivote.isError) return Err(pivote.errorOrNull!);

    final gestiones = await container.oportunidadesRepository.listAllGestiones();
    if (gestiones.isError) return Err(gestiones.errorOrNull!);

    final piv = pivote.valueOrNull!;
    final total = piv
        .where((e) => e.esTotal)
        .cast<PivoteAccionStatusDto?>()
        .firstWhere(
          (e) => e != null,
          orElse: () => null,
        );

    final rows = gestiones.valueOrNull!;
    final byAccion = <String, List<int>>{};
    var logradoCount = 0;
    // Gestiones realizadas = solo En Proceso (excluye Por Contactar y Negocio Logrado).
    var gestionesRealizadas = 0;
    final clientIds = <String>{};

    for (final dto in rows) {
      final accion = (dto.accionComerc ?? 'Acción').trim().isEmpty
          ? 'Acción'
          : (dto.accionComerc ?? 'Acción');
      final status = statusFromApi(
        idStatus: dto.idStatus,
        label: dto.descripStatus,
      );
      final bucket = byAccion.putIfAbsent(accion, () => [0, 0, 0]);
      if (status == OpportunityStatus.prospecto ||
          status == OpportunityStatus.noLogrado) {
        // Completado/Cancelado (id 4) se muestra como Por Contactar.
        bucket[0]++;
      } else if (status == OpportunityStatus.enAnalisis ||
          status == OpportunityStatus.negociacion) {
        bucket[1]++;
        gestionesRealizadas++;
      } else if (status == OpportunityStatus.logrado) {
        bucket[2]++;
        logradoCount++;
      }
      final id = dto.idClte ?? dto.documento;
      if (id != null && id.trim().isNotEmpty) clientIds.add(id.trim());
    }

    final funnel = <FunnelRow>[
      for (final e in byAccion.entries)
        FunnelRow(
          action: e.key,
          prospecto: e.value[0],
          analisis: e.value[1],
          logrado: e.value[2],
        ),
      FunnelRow(
        action: 'Total',
        prospecto: byAccion.values.fold(0, (a, b) => a + b[0]),
        analisis: byAccion.values.fold(0, (a, b) => a + b[1]),
        logrado: byAccion.values.fold(0, (a, b) => a + b[2]),
        isTotal: true,
      ),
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
