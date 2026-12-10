import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';
import 'support/status_samples.dart';

void main() {
  test('etapas configuradas sobre los ids de la BD', () {
    expect(TestStatus.porContactar.isActive, isTrue);
    expect(TestStatus.negociacion.isActive, isTrue);
    expect(TestStatus.logrado.isWon, isTrue);
    expect(TestStatus.logrado.isActive, isFalse);
    expect(TestStatus.noLogrado.isLost, isTrue);
    expect(TestStatus.noLogrado.isActive, isFalse);
  });

  test('estatus nuevo de la BD (sin config) sigue visible como activo', () {
    const nuevo = OpportunityStatus(id: 99, label: 'Nuevo en BD');
    expect(nuevo.label, 'Nuevo en BD');
    expect(nuevo.stage, isNull);
    expect(nuevo.isActive, isTrue);
    expect(StatusRules.toneOf(99), StatusTone.predeterminado);
  });
}
