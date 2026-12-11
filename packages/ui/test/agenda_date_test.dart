import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  final now = DateTime(2026, 12, 4, 10, 30);

  test('isPast: ayer y horas anteriores ya pasaron', () {
    expect(AgendaDate.isPast(DateTime(2026, 12, 3, 16), now), isTrue);
    expect(AgendaDate.isPast(DateTime(2026, 12, 4, 9), now), isTrue);
  });

  test('isPast: la hora que ya empezó pasó; la siguiente y el futuro valen', () {
    expect(AgendaDate.isPast(DateTime(2026, 12, 4, 10), now), isTrue);
    expect(AgendaDate.isPast(DateTime(2026, 12, 4, 11), now), isFalse);
    expect(AgendaDate.isPast(DateTime(2026, 12, 5, 8), now), isFalse);
  });

  test('fines de semana y días pasados no son agendables', () {
    final jueves = DateTime(2026, 12, 3);
    expect(AgendaDate.isBookableDay(DateTime(2026, 12, 5), jueves), isFalse); // sáb
    expect(AgendaDate.isBookableDay(DateTime(2026, 12, 6), jueves), isFalse); // dom
    expect(AgendaDate.isBookableDay(DateTime(2026, 12, 2), jueves), isFalse); // ayer
    expect(AgendaDate.isBookableDay(DateTime(2026, 12, 3), jueves), isTrue);
    expect(AgendaDate.isBookableDay(DateTime(2026, 12, 7), jueves), isTrue); // lun
  });

  test('nextBookableDay salta fin de semana y pasado', () {
    final viernes = DateTime(2026, 12, 4, 15);
    expect(
      AgendaDate.nextBookableDay(DateTime(2026, 12, 5), viernes),
      DateTime(2026, 12, 7),
    );
    expect(
      AgendaDate.nextBookableDay(DateTime(2026, 11, 1), viernes),
      DateTime(2026, 12, 4),
    );
  });
}