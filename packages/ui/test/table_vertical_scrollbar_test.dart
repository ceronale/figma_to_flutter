import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets('barra vertical fija al borde visible aunque la tabla sea ancha',
      (tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: ScrollableTableHost(
          minWidth: 1400,
          verticalScrollbar: true,
          child: Builder(
            builder: (context) => ListView.builder(
              controller: TableVerticalScope.maybeOf(context)?.controller,
              itemCount: 60,
              itemBuilder: (_, i) =>
                  SizedBox(height: 40, child: Text('fila $i')),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final bars = tester.widgetList<Scrollbar>(find.byType(Scrollbar)).toList();
    expect(bars.length, 2);
    // La barra vertical vive fuera del scroll horizontal: su ancho es el del viewport.
    final vBar = find.byType(Scrollbar).first;
    expect(tester.getSize(vBar).width, 600);
    final ctrl =
        TableVerticalScope.maybeOf(tester.element(find.text('fila 0')))!
            .controller;
    expect(ctrl.hasClients, isTrue);
    expect(ctrl.position.maxScrollExtent, greaterThan(0));
  });
}
