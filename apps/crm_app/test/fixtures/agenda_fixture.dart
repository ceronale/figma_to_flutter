import 'package:ui/ui.dart';

/// Semilla de citas alrededor de [anchor] (día "hoy" de la agenda).
List<AgendaEvent> agendaEventsFixture([DateTime? anchor]) {
  final today = AgendaDate.dateOnly(anchor ?? DateTime.now());
  final week = AgendaDate.weekStart(today);
  final todayOffset = today.difference(week).inDays;

  DateTime at(int dayOffset, int hour, [int minute = 0]) {
    final day = week.add(Duration(days: dayOffset));
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  return [
    AgendaEvent(
      id: 'e1',
      start: at(0, 9),
      end: at(0, 10),
      clientName: 'Carlos Pérez',
      topic: 'Visita comercial',
    ),
    AgendaEvent(
      id: 'e2',
      start: at(0, 14),
      end: at(0, 15),
      clientName: 'María Rodríguez',
      topic: 'Seguimiento',
    ),
    AgendaEvent(
      id: 'e3',
      start: at(1, 12),
      end: at(1, 13),
      clientName: 'Luis Hernández',
      topic: 'Crédito',
    ),
    AgendaEvent(
      id: 'e4',
      start: at(1, 15),
      end: at(1, 16),
      clientName: 'Ana Martínez',
      topic: 'Cierre',
    ),
    AgendaEvent(
      id: 'e5',
      start: at(2, 9),
      end: at(2, 10),
      clientName: 'José Ramírez',
      topic: 'Kickoff',
    ),
    AgendaEvent(
      id: 'e6',
      start: at(2, 13),
      end: at(2, 14),
      clientName: 'Lucía Fernández',
      topic: 'Revisión',
    ),
    AgendaEvent(
      id: 'e7',
      start: at(todayOffset, 10),
      end: at(todayOffset, 10, 30),
      clientName: 'Victoria Gómez',
      topic: 'Seguimiento comercial',
      room: 'Sala de reuniones A',
    ),
    AgendaEvent(
      id: 'e8',
      start: at(todayOffset, 11, 30),
      end: at(todayOffset, 12, 30),
      clientName: 'Diego Sánchez',
      topic: 'Propuesta de crédito',
    ),
    AgendaEvent(
      id: 'e9',
      start: at(todayOffset, 15),
      end: at(todayOffset, 16),
      clientName: 'Andrea Torres',
      topic: 'Revisión de portafolio',
    ),
    AgendaEvent(
      id: 'e10',
      start: at(4, 9),
      end: at(4, 10),
      clientName: 'Roberto Díaz',
      topic: 'Prospecto',
    ),
    AgendaEvent(
      id: 'e11',
      start: at(4, 14),
      end: at(4, 15),
      clientName: 'Valentina Ruiz',
      topic: 'Portafolio',
    ),
  ];
}

List<AgendaProspect> agendaProspectsFixture() {
  return const [
    AgendaProspect(
      id: 'p1',
      name: 'Inversiones Andinas, C.A.',
      rif: 'J-30111222',
      lastManagementDate: '28/09/2026',
      status: AgendaProspectStatus.sinAgendar,
      economicGroup: 'Grupo Andino',
      product: 'Crédito comercial',
      contact: 'Ana Ruiz',
    ),
    AgendaProspect(
      id: 'p2',
      name: 'Comercial Delta, C.A.',
      rif: 'J-30444555',
      lastManagementDate: '30/09/2026',
      status: AgendaProspectStatus.sinAgendar,
      economicGroup: 'Grupo Caribe',
      product: 'C2P',
      contact: 'Luis Mora',
    ),
    AgendaProspect(
      id: 'p3',
      name: 'Logística Oriente, C.A.',
      rif: 'J-30777888',
      lastManagementDate: '01/10/2026',
      status: AgendaProspectStatus.sinAgendar,
      economicGroup: 'Grupo Mercantil',
      product: 'Crédito de Vehículo',
      contact: 'Pedro Silva',
    ),
    AgendaProspect(
      id: 'p4',
      name: 'Alimentos del Sur, C.A.',
      rif: 'J-30999000',
      lastManagementDate: '25/09/2026',
      status: AgendaProspectStatus.sinAgendar,
      economicGroup: 'Grupo Andino',
      product: 'Crédito personal',
      contact: 'María León',
    ),
    AgendaProspect(
      id: 'p5',
      name: 'Tech Nova, C.A.',
      rif: 'J-31222333',
      lastManagementDate: '20/09/2026',
      status: AgendaProspectStatus.agendado,
      economicGroup: 'Grupo Mercantil',
      product: 'Afiliaciones de Servicio',
      contact: 'Carla Díaz',
    ),
    AgendaProspect(
      id: 'p6',
      name: 'Construcciones Atlas',
      rif: 'J-31555666',
      lastManagementDate: '18/09/2026',
      status: AgendaProspectStatus.agendado,
      economicGroup: 'Grupo Caribe',
      product: 'Crédito hipotecario',
      contact: 'Jorge Peña',
    ),
    AgendaProspect(
      id: 'p7',
      name: 'Servicios Rápidos XL',
      rif: 'J-31888999',
      lastManagementDate: '15/09/2026',
      status: AgendaProspectStatus.sinAgendar,
      economicGroup: 'Grupo Andino',
      product: 'Crédito comercial',
      contact: 'Elena Soto',
    ),
    AgendaProspect(
      id: 'p8',
      name: 'Farmacéutica Norte',
      rif: 'J-32000111',
      lastManagementDate: '12/09/2026',
      status: AgendaProspectStatus.sinAgendar,
      economicGroup: 'Grupo Mercantil',
      product: 'C2P',
      contact: 'Ricardo Vásquez',
    ),
  ];
}
