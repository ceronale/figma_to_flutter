import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  test('formatMoney agrupa miles y fija 2 decimales', () {
    expect(AppInput.formatMoney('5000.0'), '5.000,00');
    expect(AppInput.formatMoney('100.50'), '100,50');
    expect(AppInput.formatMoney('131500'), '131.500,00');
    expect(AppInput.formatMoney('1234567.891'), '1.234.567,89');
    expect(AppInput.formatMoney('0'), '0,00');
  });

  test('formatMoney devuelve el texto original si no es número', () {
    expect(AppInput.formatMoney('abc'), 'abc');
    expect(AppInput.formatMoney(''), '');
  });
}