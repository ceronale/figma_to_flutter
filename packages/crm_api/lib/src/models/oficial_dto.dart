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
    final carnet = (json['carnetOficial'] as String?)?.trim() ?? '';
    final correo = (json['correo'] as String?)?.trim() ?? '';
    if (carnet.isEmpty || correo.isEmpty) return null;
    return OficialDto(
      carnetOficial: carnet,
      correo: correo,
      nomOficial: (json['nomOficial'] as String?)?.trim() ?? '',
      nomUnidad: json['nomUnidad'] as String?,
    );
  }
}
