import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets('Añadir prospecto: submit vacío muestra errores en cada campo',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AddProspectModal(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Añadir Prospecto'));
    await tester.pumpAndSettle();

    expect(find.text(AppInputMessages.required), findsWidgets);
    expect(find.text(AppInputMessages.selectRequired), findsNWidgets(2));
    // Modal sigue abierto: no envió basura.
    expect(find.text('Añadir prospecto'), findsOneWidget);
  });

  testWidgets('Añadir prospecto: RIF inválido muestra error de formato',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AddProspectModal(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // El formatter solo deja letra+dígitos; forzamos validación con texto corto.
    await tester.enterText(find.byType(TextField).first, 'V12');
    await tester.tap(find.text('Añadir Prospecto'));
    await tester.pumpAndSettle();

    expect(find.text(AppInputMessages.rif), findsOneWidget);
  });

  testWidgets('Reserva cita: sin cliente muestra error en el select',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AgendaReservePanel(
            initialDay: DateTime(2026, 12, 4),
            clients: const [
              AppSearchableOption(value: 'g1', label: 'Grupo 1'),
            ],
            onConfirm: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Borrar motivo por defecto para forzar required también.
    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.text('Agendar cita'));
    await tester.pumpAndSettle();

    expect(find.text(AppInputMessages.selectRequired), findsOneWidget);
    expect(find.text(AppInputMessages.required), findsOneWidget);
    expect(find.text('Reserva de cita'), findsOneWidget);
  });
}
