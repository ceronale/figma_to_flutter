import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  group('AgendaEvent.resolvedVisitaId', () {
    test('resuelve visitaId o prefijo v', () {
      final start = DateTime(2026, 12, 1, 10);
      final withField = AgendaEvent(
        id: 'local',
        start: start,
        end: start.add(const Duration(hours: 1)),
        clientName: 'A',
        topic: 'T',
        visitaId: 7,
      );
      expect(withField.resolvedVisitaId, 7);

      final fromId = AgendaEvent(
        id: 'v15',
        start: start,
        end: start.add(const Duration(hours: 1)),
        clientName: 'A',
        topic: 'T',
      );
      expect(fromId.resolvedVisitaId, 15);

      final local = AgendaEvent(
        id: 'e7',
        start: start,
        end: start.add(const Duration(hours: 1)),
        clientName: 'A',
        topic: 'T',
      );
      expect(local.resolvedVisitaId, isNull);
    });
  });
}
