import '../core/result.dart';
import '../models/dtos.dart';
import '../services/formulario_api.dart';

class FormularioRepository {
  FormularioRepository({required FormularioApi api}) : _api = api;

  final FormularioApi _api;

  Future<Result<FormularioAccionDto>> patch(
    int idReg,
    FormularioPatchRequest request,
  ) =>
      _api.patch(idReg, request);
}
