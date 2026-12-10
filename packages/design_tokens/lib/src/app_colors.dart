import 'package:flutter/material.dart';

/// Primitive + semantic palette extracted from aplicacion-sistematica.
abstract final class AppColors {
  static const primary = Color(0xFF004E9B);
  static const primaryDeep = Color(0xFF05219E);
  static const primaryBright = Color(0xFF0316BD);
  static const accent = Color(0xFFFF5800);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF7F7F7);
  static const surfaceAlt = Color(0xFFF2F2F2);
  static const textPrimary = Color(0xFF333333);
  static const textSecondary = Color(0xFF666666);
  static const textMuted = Color(0xFFA1A1A1);
  static const border = Color(0xFFC8C8C8);
  static const borderStrong = Color(0xFFC4C4C4);
  static const info = Color(0xFF469DD5);

  // Feedback semántico (alertas, toasts, errores de formulario).
  static const success = Color(0xFF1E7B3A);
  static const successSoft = Color(0xFFE6F4EA);
  static const warning = Color(0xFF9A5B00);
  static const warningSoft = Color(0xFFFFF4DC);
  static const error = Color(0xFFC62828);
  static const errorSoft = Color(0xFFFDECEA);
  static const statusAnalisis = Color(0xFFFFE6B3);
  static const statusNegociacion = Color(0xFFE9DFFF);
  static const statusProspecto = Color(0xFFDFF3FF);
  static const statusNoLogrado = Color(0xFFE8E8E8);
  static const statusLogrado = Color(0xFFD4EDDA);
  static const statusHighlight = Color(0xFFFAE831);
}
