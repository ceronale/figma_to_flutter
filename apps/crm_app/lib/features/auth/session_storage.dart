import 'package:shared_preferences/shared_preferences.dart';

/// Guarda solo el correo del último oficial para restaurar la sesión.
///
/// Nunca se persiste la credencial (token): al volver a abrir la app se
/// vuelve a validar el correo contra la API.
abstract interface class SessionStorage {
  Future<String?> readEmail();

  Future<void> writeEmail(String email);

  Future<void> clear();
}

class SharedPrefsSessionStorage implements SessionStorage {
  static const _key = 'auth.email';

  @override
  Future<String?> readEmail() async {
    try {
      final v = (await SharedPreferences.getInstance()).getString(_key);
      return (v == null || v.trim().isEmpty) ? null : v.trim();
    } catch (_) {
      return null; // almacenamiento bloqueado (modo privado, etc.)
    }
  }

  @override
  Future<void> writeEmail(String email) async {
    try {
      await (await SharedPreferences.getInstance()).setString(_key, email);
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    try {
      await (await SharedPreferences.getInstance()).remove(_key);
    } catch (_) {}
  }
}

/// En memoria (tests).
class MemorySessionStorage implements SessionStorage {
  MemorySessionStorage([this.email]);

  String? email;

  @override
  Future<String?> readEmail() async => email;

  @override
  Future<void> writeEmail(String value) async => email = value;

  @override
  Future<void> clear() async => email = null;
}
