import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  final now = DateTime(2026, 12, 4, 10, 30);

  test('isPast: ayer y horas anteriores ya pasaron', () {
    expect(AgendaDate.isPast(DateTime(2026, 12, 3, 16), now), isTrue);
    expect(AgendaDate.isPast(DateTime(2026, 12, 4, 9), now), isTrue);
  });

  test('isPast: la hora en curso y el futuro todavía valen', () {
    expect(AgendaDate.isPast(DateTime(2026, 12, 4, 10), now), isFalse);
    expect(AgendaDate.isPast(DateTime(2026, 12, 4, 11), now), isFalse);
    expect(AgendaDate.isPast(DateTime(2026, 12, 5, 8), now), isFalse);
  });
}