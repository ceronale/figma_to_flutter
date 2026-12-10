import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

Widget _wrap(Widget child) => MaterialApp(theme: AppTheme.light(), home: child);

void main() {
  group('AppInput email', () {
    test('acepta correos válidos y rechaza el resto', () {
      for (final ok in ['ana@example.com', 'a.b+c@mail.empresa.com.ve']) {
        expect(AppInput.validate(AppInputKind.email, ok), isNull, reason: ok);
      }
      for (final bad in [
        'ana',
        'ana@',
        '@x.com',
        'a@b',
        'a b@x.com',
        'a@x..com'
      ]) {
        expect(
          AppInput.validate(AppInputKind.email, bad),
          AppInputMessages.email,
          reason: bad,
        );
      }
      expect(
        AppInput.validate(AppInputKind.email, '', required: true),
        AppInputMessages.required,
      );
      expect(
        AppInput.validate(AppInputKind.email, '${'a' * 250}@x.com'),
        AppInputMessages.maxLength,
      );
    });
  });

  group('LoginScreen', () {
    testWidgets('valida antes de enviar y entrega el correo normalizado',
        (tester) async {
      final sent = <String>[];
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_wrap(LoginScreen(onSubmit: sent.add)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(sent, isEmpty);
      expect(find.text(AppInputMessages.required), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'mal');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(sent, isEmpty);
      expect(find.text(AppInputMessages.email), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Ana@Example.com');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(sent, ['ana@example.com']);
    });

    testWidgets('no deja escribir espacios', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_wrap(LoginScreen(onSubmit: (_) {})));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), ' a na @x.com ');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'ana@x.com',
      );
    });

    testWidgets('cargando o bloqueado no envía y avisa', (tester) async {
      var sent = 0;
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _wrap(
          LoginScreen(
            onSubmit: (_) => sent++,
            lockedSeconds: 12,
            initialEmail: 'ana@x.com',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Demasiados intentos'), findsOneWidget);
      expect(find.textContaining('12 s'), findsOneWidget);
      await tester.tap(find.text('Continuar'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(sent, 0);
    });

    testWidgets('muestra el error recibido', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _wrap(
          LoginScreen(
            onSubmit: (_) {},
            errorTitle: 'Sin conexión',
            errorMessage: 'Revisa tu internet',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión'), findsOneWidget);
      expect(find.text('Revisa tu internet'), findsOneWidget);
    });

    testWidgets('modo Microsoft: sin campo de correo, un solo botón',
        (tester) async {
      final sent = <String>[];
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _wrap(LoginScreen(onSubmit: sent.add, microsoft: true)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(
          find.text('Usa tu cuenta corporativa de Microsoft.'), findsOneWidget);

      await tester.tap(find.text('Iniciar sesión con Microsoft'));
      await tester.pumpAndSettle();
      expect(sent, ['']);
    });

    testWidgets('en pantalla angosta no se desborda', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_wrap(LoginScreen(onSubmit: (_) {})));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });
  });

  group('CrmUserMenu', () {
    test('iniciales', () {
      expect(CrmUserMenu.initialsOf('Ana Torres'), 'AT');
      expect(CrmUserMenu.initialsOf('ana'), 'A');
      expect(CrmUserMenu.initialsOf('  '), '?');
      expect(CrmUserMenu.initialsOf('Ana María de Torres'), 'AT');
    });

    testWidgets('el menú ofrece cerrar sesión', (tester) async {
      var out = 0;
      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: Center(
              child: CrmUserMenu(
                name: 'Ana Torres',
                email: 'ana@x.com',
                onSignOut: () => out++,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('AT'));
      await tester.pumpAndSettle();
      expect(find.text('ana@x.com'), findsOneWidget);
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(out, 1);
    });
  });
}
