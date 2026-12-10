import 'package:crm_app/data/repositories/agenda_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/mock_api.dart';

void main() {
  test('listEvents: solo visitas con fecha, etiquetadas con el nombre del grupo',
      () async {
    final container = mockContainer({
      '/visitas-mensuales': [
        {
          'idVisita': 4,
          'codGrupo': '1323132',
          'fchHhVisita': '2026-11-21T08:30:00',
          'indicVisita': true,
        },
        {'idVisita': 5, 'codGrupo': '1323132'}, // sin fecha: se omite
      ],
      '/dim-grupos-economicos': [
        {'codGrupo': '1323132', 'nomGrupo': 'Grupo Demo'},
      ],
    });
    addTearDown(container.dispose);

    final result = await AgendaAppRepository(container).listEvents();
    expect(result.isOk, isTrue, reason: '${result.errorOrNull}');
    final events = result.valueOrNull!;
    expect(events, hasLength(1));
    expect(events.single.id, 'v4');
    expect(events.single.clientName, 'Grupo Demo');
    expect(events.single.start, DateTime(2026, 11, 21, 8, 30));
    expect(events.single.topic, 'Visita realizada');
  });

  test('listProspects: un cliente agendable por grupo económico', () async {
    final container = mockContainer({
      '/dim-grupos-economicos': [
        {'codGrupo': '1323132', 'nomGrupo': 'Grupo Demo'},
        {'codGrupo': '1323133', 'nomGrupo': 'Grupo Dos'},
      ],
    });
    addTearDown(container.dispose);

    final result = await AgendaAppRepository(container).listProspects();
    expect(result.isOk, isTrue, reason: '${result.errorOrNull}');
    final prospects = result.valueOrNull!;
    expect(prospects.map((p) => p.name), ['Grupo Demo', 'Grupo Dos']);
    expect(prospects.first.economicGroup, '1323132');
    expect(prospects.first.status, AgendaProspectStatus.sinAgendar);
  });

  test('listEvents: error de la API se propaga', () async {
    final container = mockContainer({});
    addTearDown(container.dispose);
    final result = await AgendaAppRepository(container).listEvents();
    expect(result.isError, isTrue);
  });

  test('createEvent sin cliente falla sin llamar a la API ni inventar grupo',
      () async {
    final container = mockContainer({});
    addTearDown(container.dispose);

    final start = DateTime(2026, 12, 3, 9);
    final result = await AgendaAppRepository(container).createEvent(
      AgendaEventDraft(
        start: start,
        end: start.add(const Duration(hours: 1)),
        clientName: '  ',
        topic: 'Visita',
      ),
    );

    expect(result.isError, isTrue);
  });
}
