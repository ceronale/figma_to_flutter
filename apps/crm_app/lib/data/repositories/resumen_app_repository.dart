import 'package:crm_api/crm_api.dart';
import 'package:ui/ui.dart';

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
  Future<Result<ResumenSnapshot>> load({String? periodo}) async {
    final pivote = await container.oficialApi.getTotalesAccionVsStatus(
      periodo: periodo,
    );
    if (pivote.isError) return Err(pivote.errorOrNull!);

    final piv = pivote.valueOrNull!;
    final total = piv
        .where((e) => e.esTotal)
        .cast<PivoteAccionStatusDto?>()
        .firstWhere(
          (e) => e != null,
          orElse: () => null,
        );

    final funnel = <FunnelRow>[
      for (final row in piv.where((e) => !e.esTotal))
        FunnelRow(
          action: row.accionComerc ?? 'Acción',
          prospecto: row.porContactar,
          analisis: row.enProceso,
          logrado: row.negocioLogrado,
        ),
      if (total != null)
        FunnelRow(
          action: 'Total',
          prospecto: total.porContactar,
          analisis: total.enProceso,
          logrado: total.negocioLogrado,
          isTotal: true,
        ),
    ];

    // KPIs alineados a columnas visibles (sin Completado).
    final gestionesVisibles = total == null
        ? 0
        : total.porContactar + total.enProceso + total.negocioLogrado;
    final monto = total?.totalMontoOportunidad ?? '0';
    final kpis = <(String, String)>[
      ('Total clientes', '${total?.totalClientes ?? 0}'),
      ('Gestiones', '$gestionesVisibles'),
      ('Negocio logrado', '${total?.negocioLogrado ?? 0}'),
      ('Oportunidad (\$)', '\$$monto'),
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
}
