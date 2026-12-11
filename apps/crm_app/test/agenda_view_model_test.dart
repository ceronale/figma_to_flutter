import 'package:crm_api/crm_api.dart';
import 'package:crm_app/features/agenda/agenda_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'fixtures/agenda_fixture.dart';
import 'support/fakes.dart';

void main() {
  final today = DateTime(2026, 12, 1); // martes
  late FakeAgenda source;
  late AgendaViewModel vm;
  late RecordingFeedbackSink feedback;

  AgendaEventDraft draftAt(DateTime day, int hour, {String client = 'G1'}) =>
      AgendaEventDraft(
        start: DateTime(day.year, day.month, day.day, hour),
        end: DateTime(day.year, day.month, day.day, hour + 1),
        clientName: client,
        topic: 'Visita',
      );

  setUp(() {
    source = FakeAgenda(
      events: agendaEventsFixture(today),
      prospects: agendaProspectsFixture(),
    );
    feedback = RecordingFeedbackSink();
    vm = AgendaViewModel(agenda: source, now: today, feedback: feedback);
    addTearDown(vm.dispose);
  });

  test('reload carga citas y clientes agendables', () async {
    expect(vm.loading, isTrue);
    await vm.reload();
    expect(vm.loading, isFalse);
    expect(vm.error, isNull);
    expect(vm.events, hasLength(11));
    expect(vm.prospects, hasLength(8));
    expect(vm.selectedDay, today);
  });

  test('error al listar deja el error visible y sin citas', () async {
    source.failNextList = true;
    await vm.reload();
    expect(vm.error, isNotNull);
    expect(vm.error, isNot(contains('Exception')));
    expect(vm.errorTitle, 'No se pudo cargar la agenda');
    expect(vm.events, isEmpty);
    expect(vm.loading, isFalse);
  });

  test('dayEvents solo trae el día seleccionado, ordenado', () async {
    await vm.reload();
    final hours = vm.dayEvents.map((e) => e.start).toList();
    expect(hours, isNotEmpty);
    expect(vm.dayEvents.every((e) => e.isSameDay(today)), isTrue);
    expect([...hours]..sort(), hours);
    expect(vm.dayEvents.length, lessThan(vm.events.length));

    vm.selectDay(DateTime(2026, 11, 30));
    expect(vm.dayEvents.every((e) => e.isSameDay(DateTime(2026, 11, 30))),
        isTrue);
  });

  test('navegar semanas mueve el día seleccionado al inicio de la semana',
      () async {
    await vm.reload();
    final start = vm.weekStart;
    vm.nextWeek();
    expect(vm.weekStart, start.add(const Duration(days: 7)));
    expect(vm.selectedDay, vm.weekStart);
    vm.previousWeek();
    expect(vm.weekStart, start);
  });

  test('clientOptions une prospectos y clientes de las citas, sin repetir',
      () async {
    await vm.reload();
    final labels = vm.clientOptions.map((o) => o.label).toList();
    expect(labels, contains('Inversiones Andinas, C.A.'));
    expect(labels, contains('Victoria Gómez'));
    expect(labels.toSet().length, labels.length);
    expect(labels, [...labels]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())));
  });

  test('saveEvent crea la cita, muestra su día y cierra el panel', () async {
    await vm.reload();
    vm.openReserve(day: DateTime(2026, 12, 3), hour: 10);
    expect(vm.reserveOpen, isTrue);

    await vm.saveEvent(draftAt(DateTime(2026, 12, 3), 10));

    expect(vm.events, hasLength(12));
    expect(vm.selectedDay, DateTime(2026, 12, 3));
    expect(vm.reserveOpen, isFalse);
    expect(vm.error, isNull);
    expect(vm.loading, isFalse);
    expect(feedback.successes.single, startsWith('Cita agendada|'));
  });

  test('saveEvent rechaza una hora ya ocupada sin llamar a la API', () async {
    await vm.reload();
    // e7 ocupa las 10:00 de hoy.
    await vm.saveEvent(draftAt(today, 10));
    expect(feedback.warnings.single, contains('Ya existe una cita a las'));
    expect(feedback.successes, isEmpty);
    expect(vm.events, hasLength(11));
  });

  test('saveEvent con error de la API conserva el panel y muestra el error',
      () async {
    await vm.reload();
    vm.openReserve(day: DateTime(2026, 12, 3), hour: 10);
    source.failNextWrite = const BusinessFailure('boom', code: 422);

    await vm.saveEvent(draftAt(DateTime(2026, 12, 3), 10));

    expect(feedback.errors, hasLength(1));
    expect(feedback.lastError, contains('boom'));
    expect(feedback.retries.single, isNull); // regla de negocio: no se reintenta igual
    expect(vm.reserveOpen, isTrue);
    expect(vm.events, hasLength(11));
    expect(vm.loading, isFalse);
  });

  test('saveEvent sin red ofrece reintentar y guarda al reintentar', () async {
    await vm.reload();
    vm.openReserve(day: DateTime(2026, 12, 3), hour: 10);
    source.failNextWrite = const NetworkFailure('sin red');

    await vm.saveEvent(draftAt(DateTime(2026, 12, 3), 10));
    expect(feedback.lastError, startsWith('Sin conexión|'));
    final retry = feedback.retries.single;
    expect(retry, isNotNull);

    retry!();
    await Future<void>.delayed(Duration.zero);
    expect(vm.events, hasLength(12));
    expect(feedback.successes, hasLength(1));
  });

  test('editar una cita la actualiza en la lista', () async {
    await vm.reload();
    final e7 = vm.events.firstWhere((e) => e.id == 'e7');
    vm.openEdit(e7);
    expect(vm.editing, e7);

    await vm.saveEvent(
      AgendaEventDraft(
        start: e7.start,
        end: e7.end,
        clientName: 'Victoria Gómez',
        topic: 'Cambiado',
      ),
    );

    expect(vm.events.firstWhere((e) => e.id == 'e7').topic, 'Cambiado');
    expect(vm.editing, isNull);
    expect(vm.reserveOpen, isFalse);
  });

  test('moveEvent persiste la nueva hora', () async {
    await vm.reload();
    final e9 = vm.events.firstWhere((e) => e.id == 'e9'); // hoy 15:00
    await vm.moveEvent(e9, today, 16);
    expect(vm.events.firstWhere((e) => e.id == 'e9').start.hour, 16);
    expect(feedback.successes.single, startsWith('Cita movida|'));
    expect(
      source.events.firstWhere((e) => e.id == 'e9').start.hour,
      16,
    );
  });

  test('moveEvent sobre una hora ocupada no cambia nada', () async {
    await vm.reload();
    final e9 = vm.events.firstWhere((e) => e.id == 'e9');
    await vm.moveEvent(e9, today, 10); // ocupada por e7
    expect(feedback.warnings.single, contains('No se puede mover'));
    expect(vm.events.firstWhere((e) => e.id == 'e9').start.hour, 15);
  });

  test('moveEvent con error de la API restaura la lista', () async {
    await vm.reload();
    final e9 = vm.events.firstWhere((e) => e.id == 'e9');
    source.failNextWrite = const BusinessFailure('boom', code: 422);

    await vm.moveEvent(e9, today, 16);

    expect(feedback.errors, hasLength(1));
    expect(vm.events.firstWhere((e) => e.id == 'e9').start.hour, 15);
  });

  test('saveMass crea las citas y vuelve al calendario', () async {
    await vm.reload();
    vm.setMode(AgendaViewMode.masiva);
    final day = DateTime(2026, 12, 4);
    final updated = [
      for (final p in vm.prospects)
        if (p.id == 'p1') p.copyWith(status: AgendaProspectStatus.agendado) else p,
    ];

    await vm.saveMass(
      day,
      const [AgendaMassSlot(prospectId: 'p1', hour: 8, topic: 'Visita')],
      updated,
    );

    expect(vm.mode, AgendaViewMode.semana);
    expect(vm.selectedDay, day);
    expect(vm.events.where((e) => e.clientName == 'Inversiones Andinas, C.A.'),
        hasLength(1));
    expect(
      vm.prospects.firstWhere((p) => p.id == 'p1').status,
      AgendaProspectStatus.agendado,
    );
    expect(vm.loading, isFalse);
    expect(feedback.successes.single, startsWith('Citas agendadas|'));
  });

  test('saveMass con error de la API no cambia de modo', () async {
    await vm.reload();
    vm.setMode(AgendaViewMode.masiva);
    source.failNextWrite = const BusinessFailure('boom', code: 422);

    await vm.saveMass(
      today,
      const [AgendaMassSlot(prospectId: 'p1', hour: 9)],
      vm.prospects,
    );

    expect(feedback.errors, hasLength(1));
    expect(vm.mode, AgendaViewMode.masiva);
    expect(vm.loading, isFalse);
  });

  group('robustez', () {
    test('no agenda sábado ni domingo', () async {
      await vm.reload();
      final before = source.events.length;

      await vm.saveEvent(draftAt(DateTime(2026, 12, 5), 10)); // sábado

      expect(source.events.length, before);
      expect(feedback.warnings.single, contains('sábados ni domingos'));
    });

    test('no mueve una cita a fin de semana', () async {
      await vm.reload();
      final e = vm.events.first;

      await vm.moveEvent(e, DateTime(2026, 12, 6), 10); // domingo

      expect(feedback.warnings.single, contains('sábado o domingo'));
      expect(vm.events.firstWhere((x) => x.id == e.id).start, e.start);
    });

    test('masivo: un fin de semana se rechaza antes de guardar', () async {
      await vm.reload();
      final before = source.events.length;

      await vm.saveMass(
        DateTime(2026, 12, 5),
        const [AgendaMassSlot(prospectId: 'p1', hour: 10)],
        vm.prospects,
      );

      expect(source.events.length, before);
      expect(feedback.warnings.single, contains('sábados ni domingos'));
    });

    test('openReserve salta fin de semana y propone la primera hora libre',
        () async {
      await vm.reload();
      vm.openReserve(day: DateTime(2026, 12, 5), hour: 10); // sábado

      expect(vm.selectedDay, DateTime(2026, 12, 7)); // lunes
      expect(vm.state, AgendaUiState.agendaReserve);
    });
    test('no crea citas en una hora que ya pasó', () async {
      await vm.reload();
      vm.openReserve(day: DateTime(2026, 11, 30), hour: 10);
      final before = source.events.length;

      await vm.saveEvent(draftAt(DateTime(2026, 11, 30), 10));

      expect(source.events.length, before);
      expect(feedback.warnings.single, contains('ya pasó'));
    });

    test('no mueve una cita al pasado', () async {
      await vm.reload();
      final e = vm.events.first;

      await vm.moveEvent(e, DateTime(2026, 11, 30), 12);

      expect(feedback.warnings.single, contains('ya pasó'));
      expect(vm.events.firstWhere((x) => x.id == e.id).start, e.start);
    });

    test('masivo: dos prospectos a la misma hora no se guardan', () async {
      await vm.reload();
      final day = DateTime(2026, 12, 4);
      final before = source.events.length;

      await vm.saveMass(
        day,
        const [
          AgendaMassSlot(prospectId: 'p1', hour: 16),
          AgendaMassSlot(prospectId: 'p2', hour: 16),
        ],
        vm.prospects,
      );

      expect(source.events.length, before);
      expect(feedback.warnings.single, contains('dos prospectos'));
    });

    test('masivo: si falla a medias, el reintento solo envía las que faltan',
        () async {
      await vm.reload();
      final day = DateTime(2026, 12, 4);
      final failing = _FailSecondCreate(source);
      final vm2 = AgendaViewModel(
        agenda: failing,
        now: today,
        feedback: feedback,
      );
      addTearDown(vm2.dispose);
      await vm2.reload();
      final free = [
        for (var h = 8; h <= 16; h++)
          if (!vm2.events.any((e) => e.isSameDay(day) && e.startsAtHour(h))) h,
      ];
      expect(free.length, greaterThanOrEqualTo(2));

      await vm2.saveMass(
        day,
        [
          AgendaMassSlot(prospectId: 'p1', hour: free[0]),
          AgendaMassSlot(prospectId: 'p2', hour: free[1]),
        ],
        vm2.prospects,
      );

      // Se creó la primera; la segunda falló. Se recargó y se avisa.
      expect(
        vm2.events.where((e) => e.isSameDay(day) && e.startsAtHour(free[0])),
        isNotEmpty,
      );
      expect(feedback.warnings.any((w) => w.contains('1 de 2')), isTrue);
      expect(feedback.errors, hasLength(1));
      expect(feedback.retries.single, isNotNull);

      // Reintento: ya no falla y no duplica la primera.
      failing.failOn = -1;
      feedback.retries.single!();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        vm2.events.where((e) => e.isSameDay(day) && e.startsAtHour(free[0])),
        hasLength(1),
      );
      expect(
        vm2.events.where((e) => e.isSameDay(day) && e.startsAtHour(free[1])),
        isNotEmpty,
      );
    });
  });}

/// Agenda que falla en la segunda creación del lote (guardado a medias).
class _FailSecondCreate extends FakeAgenda {
  _FailSecondCreate(FakeAgenda base)
      : super(events: base.events, prospects: base.prospects);

  int failOn = 2;
  int _creates = 0;

  @override
  Future<Result<bool>> createMass(
    DateTime day,
    List<AgendaMassSlot> slots,
    List<AgendaProspect> prospects,
  ) async {
    final byId = {for (final p in prospects) p.id: p};
    for (final s in slots) {
      _creates++;
      if (_creates == failOn) {
        return const Err(NetworkFailure('Sin conexión'));
      }
      final p = byId[s.prospectId]!;
      final start = DateTime(day.year, day.month, day.day, s.hour);
      await createEvent(
        AgendaEventDraft(
          start: start,
          end: start.add(const Duration(hours: 1)),
          clientName: p.economicGroup.isNotEmpty ? p.economicGroup : p.rif,
          topic: 'Visita',
        ),
      );
    }
    return const Ok(true);
  }
}