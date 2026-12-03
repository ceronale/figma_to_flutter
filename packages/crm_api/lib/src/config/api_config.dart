/// Runtime config for sistematica API.
///
/// ```
/// flutter run -d chrome \
///   --dart-define=API_BASE=http://127.0.0.1:8091 \
///   --dart-define=API_AUTH_TOKEN=Bearer local \
///   --dart-define=API_USER_ID=ana.torres@example.com \
///   --dart-define=API_CARNET=OF-10421
/// ```
class ApiConfig {
  const ApiConfig({
    this.baseUrl = 'http://127.0.0.1:8091',
    this.authorization = 'Bearer local',
    this.userId = 'ana.torres@example.com',
    this.carnetOficial = 'OF-10421',
    this.appId = 'sistematica-appl',
    this.canal = 'WEB',
    this.timeout = const Duration(seconds: 20),
  });

  final String baseUrl;
  final String authorization;
  final String userId;
  final String carnetOficial;
  final String appId;
  final String canal;
  final Duration timeout;

  bool get hasAuth => authorization.trim().isNotEmpty;
  bool get hasActor =>
      userId.trim().isNotEmpty && carnetOficial.trim().isNotEmpty;

  factory ApiConfig.fromEnvironment() {
    // Prefer API_BASE; keep API_BASE_URL as alias.
    const baseNew = String.fromEnvironment('API_BASE');
    const baseOld = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://127.0.0.1:8091',
    );
    final base = baseNew.isNotEmpty ? baseNew : baseOld;

    const tokenDefine = String.fromEnvironment('API_AUTH_TOKEN');
    const userDefine = String.fromEnvironment('API_USER_ID');
    const carnetDefine = String.fromEnvironment('API_CARNET');

    return ApiConfig(
      baseUrl: base,
      authorization:
          tokenDefine.isNotEmpty ? tokenDefine : 'Bearer local',
      userId: userDefine.isNotEmpty
          ? userDefine
          : 'ana.torres@example.com',
      carnetOficial:
          carnetDefine.isNotEmpty ? carnetDefine : 'OF-10421',
    );
  }

  ApiConfig copyWith({
    String? baseUrl,
    String? authorization,
    String? userId,
    String? carnetOficial,
    String? appId,
    String? canal,
    Duration? timeout,
  }) {
    return ApiConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      authorization: authorization ?? this.authorization,
      userId: userId ?? this.userId,
      carnetOficial: carnetOficial ?? this.carnetOficial,
      appId: appId ?? this.appId,
      canal: canal ?? this.canal,
      timeout: timeout ?? this.timeout,
    );
  }
}
