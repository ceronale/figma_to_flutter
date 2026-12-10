import 'package:ui/ui.dart';

/// Datos de ejemplo solo para tests (en la app todo viene de `dim-status`).
abstract final class TestStatus {
  static const captacion = OpportunityStatus(id: 1, label: 'Captación');
  static const analisis = OpportunityStatus(id: 4, label: 'Análisis');
  static const negociacion = OpportunityStatus(id: 5, label: 'Negociación');
  static const noLogrado =
      OpportunityStatus(id: 6, label: 'Negocio no logrado');
  static const logrado = OpportunityStatus(id: 7, label: 'Negocio logrado');

  static const all = [
    captacion,
    analisis,
    negociacion,
    noLogrado,
    logrado,
  ];
}
