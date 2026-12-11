import '../core/json_read.dart';

/// Fila de `dim-oficiales` (directorio de oficiales).
class OficialDto {
  const OficialDto({
    required this.carnetOficial,
    required this.correo,
    required this.nomOficial,
    this.nomUnidad,
  });

  final String carnetOficial;
  final String correo;
  final String nomOficial;
  final String? nomUnidad;

  static OficialDto? tryParse(Map<String, dynamic> json) {
    final carnet = jsonStr(json['carnetOficial'])?.trim() ?? '';
    final correo = jsonStr(json['correo'])?.trim() ?? '';
    if (carnet.isEmpty || correo.isEmpty) return null;
    return OficialDto(
      carnetOficial: carnet,
      correo: correo,
      nomOficial: jsonStr(json['nomOficial'])?.trim() ?? '',
      nomUnidad: jsonStr(json['nomUnidad']),
    );
  }
}
