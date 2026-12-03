import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radii.dart';
import 'app_spacing.dart';

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.success,
    required this.cardRadius,
    required this.rowGap,
    required this.statusAnalisis,
    required this.statusNegociacion,
    required this.statusProspecto,
    required this.statusNoLogrado,
    required this.statusLogrado,
  });

  final Color success;
  final double cardRadius;
  final double rowGap;
  final Color statusAnalisis;
  final Color statusNegociacion;
  final Color statusProspecto;
  final Color statusNoLogrado;
  final Color statusLogrado;

  static const light = AppTokens(
    success: AppColors.info,
    cardRadius: AppRadii.sm,
    rowGap: AppSpacing.sm,
    statusAnalisis: AppColors.statusAnalisis,
    statusNegociacion: AppColors.statusNegociacion,
    statusProspecto: AppColors.statusProspecto,
    statusNoLogrado: AppColors.statusNoLogrado,
    statusLogrado: AppColors.statusLogrado,
  );

  @override
  AppTokens copyWith({
    Color? success,
    double? cardRadius,
    double? rowGap,
    Color? statusAnalisis,
    Color? statusNegociacion,
    Color? statusProspecto,
    Color? statusNoLogrado,
    Color? statusLogrado,
  }) {
    return AppTokens(
      success: success ?? this.success,
      cardRadius: cardRadius ?? this.cardRadius,
      rowGap: rowGap ?? this.rowGap,
      statusAnalisis: statusAnalisis ?? this.statusAnalisis,
      statusNegociacion: statusNegociacion ?? this.statusNegociacion,
      statusProspecto: statusProspecto ?? this.statusProspecto,
      statusNoLogrado: statusNoLogrado ?? this.statusNoLogrado,
      statusLogrado: statusLogrado ?? this.statusLogrado,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      success: Color.lerp(success, other.success, t)!,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t)!,
      rowGap: lerpDouble(rowGap, other.rowGap, t)!,
      statusAnalisis: Color.lerp(statusAnalisis, other.statusAnalisis, t)!,
      statusNegociacion:
          Color.lerp(statusNegociacion, other.statusNegociacion, t)!,
      statusProspecto: Color.lerp(statusProspecto, other.statusProspecto, t)!,
      statusNoLogrado: Color.lerp(statusNoLogrado, other.statusNoLogrado, t)!,
      statusLogrado: Color.lerp(statusLogrado, other.statusLogrado, t)!,
    );
  }
}

extension AppTokensX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
