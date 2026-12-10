import 'package:crm_app/data/repositories/resumen_app_repository.dart';
import 'package:crm_app/features/agenda/agenda_page.dart';
import 'package:crm_app/features/negocios_activos/negocios_activos_page.dart';
import 'package:crm_app/features/negocios_logrados/negocios_logrados_page.dart';
import 'package:crm_app/features/resumen/resumen_page.dart';
import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../fixtures/agenda_fixture.dart';
import '../fixtures/opportunities_fixture.dart';

/// Shell de tests con fixtures locales (sin API / sin mock de producción).
class FixtureApp extends StatefulWidget {
  const FixtureApp({super.key});

  @override
  State<FixtureApp> createState() => _FixtureAppState();
}

class _FixtureAppState extends State<FixtureApp> {
  CrmNavItem _nav = CrmNavItem.negociosActivos;

  static final _resumenFixture = ResumenSnapshot(
    periodoLabel: 'Todas las gestiones',
    kpis: const [
      ('Total clientes', '15'),
      ('Gestiones realizadas', '2'),
      ('Negocio logrado', '7'),
      ('Oportunidad (\$)', '\$134.000'),
    ],
    columns: const [
      FunnelColumn(id: 1, label: 'Estatus A'),
      FunnelColumn(id: 2, label: 'Estatus B'),
    ],
    funnel: const [
      FunnelRow(
        action: 'Afiliaciones de Servicio',
        counts: {1: 1, 2: 4},
      ),
      FunnelRow(
        action: 'Total',
        counts: {1: 1, 2: 7},
        isTotal: true,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: CrmShell(
        selected: _nav,
        onSelect: (item) => setState(() => _nav = item),
        body: switch (_nav) {
          CrmNavItem.resumen => ResumenPage(snapshot: _resumenFixture),
          CrmNavItem.negociosActivos => NegociosActivosPage(
              opportunities: opportunitiesFixture,
              embedded: true,
            ),
          CrmNavItem.negociosLogrados => NegociosLogradosPage(
              opportunities: opportunitiesFixture,
            ),
          CrmNavItem.agenda => AgendaPage(
              now: DateTime(2026, 12, 1),
              initialEvents: agendaEventsFixture(DateTime(2026, 12, 1)),
              initialProspects: agendaProspectsFixture(),
            ),
        },
      ),
    );
  }
}
