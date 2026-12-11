import 'dart:async';

import 'package:crm_api/crm_api.dart';
import 'package:crm_app/features/auth/auth_gate.dart';
import 'package:crm_app/features/auth/auth_service.dart';
import 'package:crm_app/features/auth/auth_view_model.dart';
import 'package:crm_app/features/auth/msal_client.dart';
import 'package:crm_app/features/auth/session_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Directory implements OficialDirectory {
  _Directory(this.rows);

  final List<OficialDto> rows;
  Object? failWith;
  int calls = 0;
  Completer<void>? gate;

  @override
  Future<Result<OficialDto?>> findByCorreo(String correo) async {
    calls++;
    await gate?.future;
    final e = failWith;
    if (e != null) return Err(e as ApiException);
    for (final o in rows) {
      if (o.correo.toLowerCase() == correo.toLowerCase()) return Ok(o);
    }
    return const Ok(null);
  }
}

class _FakeMsal implements MsalClient {
  MsalAccount? account;
  String? token;
  bool failLogin = false;
  bool failInit = false;
  bool throwOnToken = false;
  bool lastForce = false;
  int loginRedirects = 0;
  final logouts = <bool>[];

  @override
  Future<MsalAccount?> initialize() async {
    if (failInit) throw Exception('access_denied');
    return account;
  }

  @override
  Future<void> loginRedirect() async {
    if (failLogin) throw Exception('popup blocked');
    loginRedirects++;
  }

  @override
  Future<String?> acquireToken({bool force = false}) async {
    lastForce = force;
    if (throwOnToken) throw Exception('network');
    return token;
  }

  @override
  Future<void> logout({bool localOnly = false}) async => logouts.add(localOnly);
}

const _ana = OficialDto(
  carnetOficial: 'OF-1',
  correo: 'Ana@Example.com',
  nomOficial: 'Ana Torres',
);

({
  _Directory dir,
  MemorySessionStorage storage,
  MutableSessionProvider session,
  AuthViewModel vm,
}) _build({
  String? saved,
  Session? dev,
  int maxAttempts = 3,
}) {
  final dir = _Directory([_ana]);
  final storage = MemorySessionStorage(saved);
  final session = MutableSessionProvider(baseAuthorization: 'Bearer base');
  final vm = AuthViewModel(
    service: ApiOficialAuthService(
      directory: dir,
      storage: storage,
      baseAuthorization: 'Bearer base',
    ),
    session: session,
    devSession: dev,
    maxAttempts: maxAttempts,
    lockDuration: const Duration(seconds: 2),
  );
  addTearDown(() {
    vm.dispose();
    session.dispose();
  });
  return (dir: dir, storage: storage, session: session, vm: vm);
}

void main() {
  group('ApiOficialAuthService', () {
    test('arma la sesión del oficial con el correo normalizado', () async {
      final b = _build();
      await b.vm.signIn('  ANA@example.com ');
      expect(b.vm.status, AuthStatus.signedIn);
      final s = b.session.current;
      expect(s.userId, 'ana@example.com');
      expect(s.carnetOficial, 'OF-1');
      expect(s.displayName, 'Ana Torres');
      expect(s.authorization, 'Bearer base');
      expect(b.storage.email, 'ana@example.com');
    });

    test('correo desconocido: mensaje genérico y no guarda nada', () async {
      final b = _build();
      await b.vm.signIn('otro@example.com');
      expect(b.vm.status, AuthStatus.signedOut);
      expect(b.vm.errorTitle, AuthViewModel.deniedTitle);
      expect(b.vm.errorMessage, AuthViewModel.deniedMessage);
      expect(b.vm.errorMessage, isNot(contains('otro@example.com')));
      expect(b.session.isSignedIn, isFalse);
      expect(b.storage.email, isNull);
    });

    test('correo mal formado ni siquiera consulta la API', () async {
      final b = _build();
      await b.vm.signIn('no-es-correo');
      expect(b.dir.calls, 0);
      expect(b.vm.status, AuthStatus.signedOut);
      expect(b.vm.errorMessage, isNotNull);
    });
  });

  group('AuthViewModel', () {
    test('sin red: error de conexión, no cuenta como intento fallido',
        () async {
      final b = _build(maxAttempts: 1);
      b.dir.failWith = const NetworkFailure('Sin conexión');
      await b.vm.signIn('ana@example.com');
      expect(b.vm.status, AuthStatus.signedOut);
      expect(b.vm.errorTitle, 'Sin conexión');
      expect(b.vm.isLocked, isFalse);
    });

    test('bloquea tras N rechazos y se desbloquea solo', () async {
      final b = _build(maxAttempts: 2);
      await b.vm.signIn('x@example.com');
      expect(b.vm.isLocked, isFalse);
      await b.vm.signIn('y@example.com');
      expect(b.vm.isLocked, isTrue);
      expect(b.vm.lockedSeconds, 2);

      final callsBefore = b.dir.calls;
      await b.vm.signIn('ana@example.com'); // ignorado mientras dura el bloqueo
      expect(b.dir.calls, callsBefore);
      expect(b.vm.status, AuthStatus.signedOut);

      await Future<void>.delayed(const Duration(milliseconds: 2300));
      expect(b.vm.isLocked, isFalse);
      await b.vm.signIn('ana@example.com');
      expect(b.vm.status, AuthStatus.signedIn);
    });

    test('un doble envío no consulta dos veces', () async {
      final b = _build();
      b.dir.gate = Completer<void>();
      final first = b.vm.signIn('ana@example.com');
      await b.vm.signIn('ana@example.com'); // ignorado: ya está entrando
      expect(b.vm.status, AuthStatus.signingIn);
      b.dir.gate!.complete();
      await first;
      expect(b.dir.calls, 1);
      expect(b.vm.status, AuthStatus.signedIn);
    });

    test('restore: correo guardado vuelve a entrar sin pedir login', () async {
      final b = _build(saved: 'ana@example.com');
      await b.vm.restore();
      expect(b.vm.status, AuthStatus.signedIn);
      expect(b.session.current.carnetOficial, 'OF-1');
    });

    test('restore: sin guardado o ya no autorizado pide login', () async {
      final none = _build();
      await none.vm.restore();
      expect(none.vm.status, AuthStatus.signedOut);

      final gone = _build(saved: 'baja@example.com');
      await gone.vm.restore();
      expect(gone.vm.status, AuthStatus.signedOut);
      expect(gone.storage.email, isNull); // se olvida
    });

    test('restore sin red conserva el correo guardado', () async {
      final b = _build(saved: 'ana@example.com');
      b.dir.failWith = const NetworkFailure('Sin conexión');
      await b.vm.restore();
      expect(b.vm.status, AuthStatus.signedOut);
      expect(b.vm.errorTitle, 'Sin conexión');
      expect(b.storage.email, 'ana@example.com');
    });

    test('sesión de desarrollo omite el login (solo si se define)', () async {
      const dev = Session(
        authorization: 'Bearer local',
        userId: 'dev@x.com',
        carnetOficial: 'OF-9',
      );
      final b = _build(dev: dev);
      await b.vm.restore();
      expect(b.vm.status, AuthStatus.signedIn);
      expect(b.dir.calls, 0);
      expect(b.session.current.carnetOficial, 'OF-9');
    });

    test('signOut borra sesión y correo guardado', () async {
      final b = _build();
      await b.vm.signIn('ana@example.com');
      await b.vm.signOut();
      expect(b.vm.status, AuthStatus.signedOut);
      expect(b.session.isSignedIn, isFalse);
      expect(b.session.current.userId, isEmpty);
      expect(b.storage.email, isNull);
      expect(b.vm.errorMessage, isNull); // cerrar sesión no es un error
    });

    test('un 401 irrecuperable vuelve al login con aviso', () async {
      final b = _build();
      await b.vm.signIn('ana@example.com');
      b.session.onUnauthorized();
      expect(b.vm.status, AuthStatus.signedOut);
      expect(b.vm.errorTitle, 'Sesión expirada');
      expect(b.vm.errorMessage, contains('expiró'));
      expect(b.storage.email, isNull);
    });
  });

  group('EntraAuthService', () {
    ({
      _FakeMsal msal,
      _Directory dir,
      MutableSessionProvider session,
      EntraAuthService service,
    }) build() {
      final msal = _FakeMsal();
      final dir = _Directory([_ana]);
      final session = MutableSessionProvider();
      addTearDown(session.dispose);
      return (
        msal: msal,
        dir: dir,
        session: session,
        service: EntraAuthService(msal: msal, directory: dir, session: session),
      );
    }

    test('signIn redirige a Microsoft y no es un error visible', () async {
      final b = build();
      final r = await b.service.signIn('');
      expect(b.msal.loginRedirects, 1);
      expect(isAuthRedirecting(r.errorOrNull), isTrue);
    });

    test('si no se puede abrir Microsoft, error claro', () async {
      final b = build();
      b.msal.failLogin = true;
      final r = await b.service.signIn('');
      expect(isAuthRedirecting(r.errorOrNull), isFalse);
      expect(
        (r.errorOrNull! as ApiException).userMessage,
        contains('Microsoft'),
      );
    });

    test('restore: sin cuenta Microsoft no hay sesión', () async {
      final b = build();
      final r = await b.service.restore();
      expect(r.valueOrNull, isNull);
      expect(b.dir.calls, 0);
    });

    test('restore: cuenta + token + oficial registrado → sesión con JWT',
        () async {
      final b = build();
      b.msal.account = const MsalAccount(username: ' Ana@Example.com ');
      b.msal.token = 'jwt123';
      final s = (await b.service.restore()).valueOrNull!;
      expect(s.authorization, 'Bearer jwt123');
      expect(s.userId, 'ana@example.com');
      expect(s.carnetOficial, 'OF-1');
      expect(s.displayName, 'Ana Torres');
      // El directorio se consultó ya con el JWT.
      expect(b.session.current.authorization, 'Bearer jwt123');
    });

    test('restore: cuenta Microsoft que no es oficial se rechaza y limpia',
        () async {
      final b = build();
      b.msal.account = const MsalAccount(username: 'otro@example.com');
      b.msal.token = 'jwt';
      final r = await b.service.restore();
      expect(isEmailNotAuthorized(r.errorOrNull), isTrue);
      expect(b.msal.logouts, [true]); // limpieza local, sin redirigir
      expect(b.session.current.authorization, isEmpty);
    });

    test('restore: sin token silencioso se pide entrar de nuevo', () async {
      final b = build();
      b.msal.account = const MsalAccount(username: 'ana@example.com');
      b.msal.token = null;
      final r = await b.service.restore();
      expect(r.valueOrNull, isNull);
      expect(b.msal.logouts, [true]);
    });

    test('restore: redirección con error de Microsoft', () async {
      final b = build();
      b.msal.failInit = true;
      final r = await b.service.restore();
      expect(
          (r.errorOrNull! as ApiException).userMessage, contains('Microsoft'));
    });

    test('bearer devuelve null si MSAL falla y respeta force', () async {
      final b = build();
      b.msal.token = 't';
      expect(await b.service.bearer(), 'Bearer t');
      await b.service.bearer(force: true);
      expect(b.msal.lastForce, isTrue);
      b.msal.throwOnToken = true;
      expect(await b.service.bearer(), isNull);
    });

    test('el VM mantiene el spinner (sin error) mientras redirige', () async {
      final b = build();
      final vm = AuthViewModel(
        service: b.service,
        session: b.session,
        requiresEmail: false,
      );
      addTearDown(vm.dispose);
      await vm.signIn('');
      expect(vm.status, AuthStatus.signingIn);
      expect(vm.errorMessage, isNull);
    });

    test('cerrar sesión redirige a Microsoft; expirar solo limpia local',
        () async {
      final b = build();
      await b.service.signOut();
      await b.service.signOut(localOnly: true);
      expect(b.msal.logouts, [false, true]);
    });
  });
  group('AuthGate', () {
    testWidgets('login → app → cerrar sesión → login', (tester) async {
      final b = _build();
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: AuthGate(
            viewModel: b.vm,
            signedInBuilder: (context, s) => Scaffold(
              body: Column(
                children: [
                  Text('Hola ${s.displayName}'),
                  TextButton(
                    onPressed: b.vm.signOut,
                    child: const Text('Salir'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bienvenido'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'otro@example.com');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text(AuthViewModel.deniedTitle), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'ana@example.com');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Hola Ana Torres'), findsOneWidget);
      expect(find.text('Iniciar sesión'), findsNothing);

      await tester.tap(find.text('Salir'));
      await tester.pumpAndSettle();
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(find.text('Hola Ana Torres'), findsNothing);
    });
  });
  group('DemoAuthService', () {
    test('entra como el oficial demo sin pasar por Microsoft', () async {
      final service = DemoAuthService(
        directory: _Directory([_ana]),
        baseAuthorization: 'Bearer local',
        demoEmail: ' ANA@example.com ',
      );
      final r = await service.signIn('');
      final s = r.valueOrNull!;
      expect(s.userId, 'ana@example.com');
      expect(s.carnetOficial, 'OF-1');
      expect(s.authorization, 'Bearer local');
      expect((await service.restore()).valueOrNull, isNull);
    });

    test('si el oficial demo no existe, rechaza', () async {
      final service = DemoAuthService(
        directory: _Directory(const []),
        baseAuthorization: 'Bearer local',
        demoEmail: 'nadie@x.com',
      );
      expect(
          isEmailNotAuthorized((await service.signIn('')).errorOrNull), isTrue);
    });
  });
}
