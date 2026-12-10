import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

Widget _host(AppFeedbackController c) => MaterialApp(
      builder: (context, child) =>
          AppFeedbackHost(controller: c, child: child!),
      home: const Scaffold(body: Center(child: Text('contenido'))),
    );

void main() {
  group('AppFeedbackController', () {
    test('muestra hasta maxVisible y el resto espera turno', () {
      final c = AppFeedbackController(maxVisible: 2);
      final a = c.show(const AppFeedback.success('a'));
      c.show(const AppFeedback.success('b'));
      c.show(const AppFeedback.success('c'));
      expect(c.entries.map((e) => e.feedback.message), ['a', 'b']);
      expect(c.pendingCount, 1);

      c.dismiss(a);
      expect(c.entries.map((e) => e.feedback.message), ['b', 'c']);
      expect(c.pendingCount, 0);
    });

    test('un aviso idéntico reemplaza al visible (no se apila)', () {
      final c = AppFeedbackController();
      final first = c.show(const AppFeedback.error('Falló'));
      final second = c.show(const AppFeedback.error('Falló'));
      expect(c.entries, hasLength(1));
      expect(second, isNot(first));
      expect(c.entries.single.id, second);
    });

    test('duración por defecto según severidad', () {
      expect(
        const AppFeedback.success('x').effectiveDuration,
        const Duration(seconds: 4),
      );
      expect(
        const AppFeedback.error('x').effectiveDuration,
        const Duration(seconds: 8),
      );
      expect(
        AppFeedback.error('x', actionLabel: 'Reintentar', onAction: () {})
            .effectiveDuration,
        const Duration(seconds: 10),
      );
    });
  });

  group('AppFeedbackHost / AppToast', () {
    testWidgets('muestra el toast y se cierra solo', (tester) async {
      final c = AppFeedbackController();
      await tester.pumpWidget(_host(c));
      c.success('Prospecto creado', title: 'Listo');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Listo'), findsOneWidget);
      expect(find.text('Prospecto creado'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('Prospecto creado'), findsNothing);
      expect(c.entries, isEmpty);
    });

    testWidgets('el botón cerrar lo quita', (tester) async {
      final c = AppFeedbackController();
      await tester.pumpWidget(_host(c));
      c.error('No se pudo guardar');
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byTooltip('Cerrar aviso'));
      await tester.pump();
      expect(find.text('No se pudo guardar'), findsNothing);
    });

    testWidgets('la acción se ejecuta y cierra el aviso', (tester) async {
      final c = AppFeedbackController();
      var retried = 0;
      await tester.pumpWidget(_host(c));
      c.error('Sin conexión', actionLabel: 'Reintentar', onAction: () => retried++);
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(retried, 1);
      expect(c.entries, isEmpty);
    });

    testWidgets('con el mouse encima no se cierra hasta salir', (tester) async {
      final c = AppFeedbackController();
      await tester.pumpWidget(_host(c));
      c.success('Guardado');
      await tester.pump(const Duration(milliseconds: 300));

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Guardado')));
      await tester.pump();

      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Guardado'), findsOneWidget);

      await mouse.moveTo(const Offset(5, 500));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('Guardado'), findsNothing);
    });

    testWidgets('anuncia el aviso a lectores de pantalla', (tester) async {
      final handle = tester.ensureSemantics();
      final c = AppFeedbackController();
      await tester.pumpWidget(_host(c));
      c.error('Falló la red');
      await tester.pump(const Duration(milliseconds: 300));

      final live = tester.widgetList<Semantics>(
        find.descendant(
          of: find.byType(AppAlert),
          matching: find.byType(Semantics),
        ),
      );
      expect(live.any((s) => s.properties.liveRegion == true), isTrue);
      handle.dispose();
    });
  });

  group('AppAlert', () {
    testWidgets('pinta título, mensaje y acción por severidad', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppAlert(
              severity: AppFeedbackSeverity.warning,
              title: 'Atención',
              message: 'Hay un conflicto',
              actionLabel: 'Revisar',
              onAction: () => taps++,
            ),
          ),
        ),
      );
      expect(find.text('Atención'), findsOneWidget);
      expect(find.text('Hay un conflicto'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      await tester.tap(find.text('Revisar'));
      expect(taps, 1);
    });

    testWidgets('CrmBanner sigue mostrando su mensaje', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: CrmBanner(message: 'Hola'))),
      );
      expect(find.text('Hola'), findsOneWidget);
    });
  });
}