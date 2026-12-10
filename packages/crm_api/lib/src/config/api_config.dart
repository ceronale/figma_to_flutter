/// Configuración técnica de la API sistematica (no incluye la sesión).
///
/// Usuario, carnet y credencial viven en `Session` / `SessionProvider`.
///
/// ```
/// flutter run -d chrome --dart-define=API_BASE=http://127.0.0.1:8091
/// ```
class ApiConfig {
  const ApiConfig({
    this.baseUrl = 'http://127.0.0.1:8091',
    this.appId = 'sistematica-appl',
    this.canal = 'WEB',
    this.timeout = const Duration(seconds: 20),
  });

  final String baseUrl;
  final String appId;
  final String canal;
  final Duration timeout;

  factory ApiConfig.fromEnvironment() {
    // Prefer API_BASE; keep API_BASE_URL as alias.
    const baseNew = String.fromEnvironment('API_BASE');
    const baseOld = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://127.0.0.1:8091',
    );
    return ApiConfig(baseUrl: baseNew.isNotEmpty ? baseNew : baseOld);
  }

  ApiConfig copyWith({
    String? baseUrl,
    String? appId,
    String? canal,
    Duration? timeout,
  }) {
    return ApiConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      appId: appId ?? this.appId,
      canal: canal ?? this.canal,
      timeout: timeout ?? this.timeout,
    );
  }
}
