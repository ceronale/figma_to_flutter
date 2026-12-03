import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Icono de filtro junto a la búsqueda (activo = borde primario suave).
class AppFilterButton extends StatelessWidget {
  const AppFilterButton({
    super.key,
    this.onPressed,
    this.active = false,
    this.activeCount = 0,
  });

  final VoidCallback? onPressed;
  final bool active;
  final int activeCount;

  @override
  Widget build(BuildContext context) {
    final on = active || activeCount > 0;
    return IconButton(
      onPressed: onPressed,
      tooltip: 'Filtro',
      style: IconButton.styleFrom(
        backgroundColor: on ? AppColors.statusProspecto : AppColors.surface,
        foregroundColor: on ? AppColors.primaryDeep : AppColors.info,
        side: BorderSide(color: on ? AppColors.primary : AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.borderSm),
      ),
      icon: Icon(Icons.tune, size: 22, color: on ? AppColors.primary : AppColors.info),
    );
  }
}

/// Limpia filtros aplicados — se muestra al lado de [AppFilterButton].
class AppFilterClearButton extends StatelessWidget {
  const AppFilterClearButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: 'Limpiar filtros',
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textSecondary,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.borderSm),
      ),
      icon: const Icon(Icons.filter_alt_off_outlined, size: 22),
    );
  }
}
