import 'package:ui/ui.dart';

/// Datos de ejemplo solo para tests (en la app todo viene de `dim-status`).
abstract final class TestStatus {
  static const porAsignar = OpportunityStatus(id: 1, label: 'Por asignar');
  static const porContactar = OpportunityStatus(id: 2, label: 'Por contactar');
  static const referido = OpportunityStatus(id: 3, label: 'Referido');
  static const analisis = OpportunityStatus(id: 4, label: 'Análisis');
  static const negociacion = OpportunityStatus(id: 5, label: 'Negociación');
  static const noLogrado =
      OpportunityStatus(id: 6, label: 'Negocio no logrado');
  static const logrado = OpportunityStatus(id: 7, label: 'Negocio logrado');

  static const all = [
    porAsignar,
    porContactar,
    referido,
    analisis,
    negociacion,
    noLogrado,
    logrado,
  ];
}
