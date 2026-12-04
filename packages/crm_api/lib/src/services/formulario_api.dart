import '../core/result.dart';
import '../models/dtos.dart';
import '../models/envelope.dart';
import 'api_client.dart';

/// C/R/U formularios-accion-comercial (editar gestión).
class FormularioApi {
  FormularioApi(this._client);

  final ApiClient _client;

  Future<Result<FormularioAccionDto>> getById(int idReg) async {
    final result = await _client.get<FormularioAccionDto>(
      '/formularios-accion-comercial/$idReg',
      query: _actorQuery(),
      mapData: (raw) => FormularioAccionDto.fromJson(decodeJsonObject(raw)),
    );
    return result.when(ok: (s) => Ok(s.data), err: Err.new);
  }

  Future<Result<FormularioAccionDto>> patch(
    int idReg,
    FormularioPatchRequest request,
  ) async {
    final result = await _client.patch<FormularioAccionDto>(
      '/formularios-accion-comercial/$idReg',
      query: _actorQuery(),
      data: request.toJson(),
      mapData: (raw) => FormularioAccionDto.fromJson(decodeJsonObject(raw)),
    );
    return result.when(ok: (s) => Ok(s.data), err: Err.new);
  }

  Map<String, String> _actorQuery() => {
        if (_client.config.userId.trim().isNotEmpty)
          'correo': _client.config.userId.trim(),
        if (_client.config.carnetOficial.trim().isNotEmpty)
          'carnetOficial': _client.config.carnetOficial.trim(),
      };
}
