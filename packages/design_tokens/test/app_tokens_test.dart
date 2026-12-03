import 'package:design_tokens/design_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppTheme.light registers AppTokens', () {
    final theme = AppTheme.light();
    expect(theme.extension<AppTokens>(), isNotNull);
    expect(theme.colorScheme.primary, AppColors.primary);
  });
}
