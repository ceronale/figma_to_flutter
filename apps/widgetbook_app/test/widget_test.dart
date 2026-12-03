import 'package:flutter_test/flutter_test.dart';
import 'package:widgetbook_app/main.dart';

void main() {
  testWidgets('widgetbook boots', (tester) async {
    await tester.pumpWidget(const CrmWidgetbook());
    await tester.pump();
    expect(find.byType(CrmWidgetbook), findsOneWidget);
  });
}
