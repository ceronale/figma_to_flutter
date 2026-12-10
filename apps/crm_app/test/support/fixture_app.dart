import 'package:crm_app/data/app_dependencies.dart';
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
import 'fakes.dart';

/// Shell de tests con datos en memoria (repositorios falsos, sin API).
class FixtureApp extends StatefulWidget {
  const FixtureApp({super.key});

  @override
  State<FixtureApp> createState() => _FixtureAppState();
}

class _FixtureAppState extends State<FixtureApp> {
  CrmNavItem _nav = CrmNavItem.negociosActivos;

  static final _now = DateTime(2026, 12, 1);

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

  late final AppDependencies _deps = fakeDependencies(
    oportunidades: FakeOportunidades(opportunitiesFixture),
    agenda: FakeAgenda(
      events: agendaEventsFixture(_now),
      prospects: agendaProspectsFixture(),
    ),
    resumen: FakeResumen(_resumenFixture),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: withDependencies(
        _deps,
        CrmShell(
          selected: _nav,
          onSelect: (item) => setState(() => _nav = item),
          body: switch (_nav) {
            CrmNavItem.resumen => const ResumenPage(),
            CrmNavItem.negociosActivos =>
              const NegociosActivosPage(embedded: true),
            CrmNavItem.negociosLogrados => const NegociosLogradosPage(),
            CrmNavItem.agenda => AgendaPage(now: _now),
          },
        ),
      ),
    );
  }
}
