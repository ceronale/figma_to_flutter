import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import 'crm_brand_assets.dart';

/// Barra superior elegante: menú + marca Mercantil + producto + usuario.
class CrmHeader extends StatelessWidget {
  const CrmHeader({
    super.key,
    this.productName = 'Gestión de Negocios DESA',
    this.userInitials = 'AA',
    this.navExpanded = true,
    this.onToggleNav,
  });

  final String productName;
  final String userInitials;

  /// Sidebar visible (desktop). Controla el ícono del hamburger.
  final bool navExpanded;

  /// Si no es null, muestra hamburger a la izquierda.
  final VoidCallback? onToggleNav;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      header: true,
      label: 'Barra superior Mercantil',
      child: Material(
        color: AppColors.primaryDeep,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                if (onToggleNav != null) ...[
                  IconButton(
                    tooltip: navExpanded
                        ? 'Ocultar menú (pantalla completa)'
                        : 'Mostrar menú',
                    onPressed: onToggleNav,
                    icon: Icon(
                      navExpanded ? Icons.menu_open : Icons.menu,
                      color: AppColors.surface,
                    ),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      foregroundColor: AppColors.surface,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Semantics(
                  label: 'Mercantil',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        CrmBrandAssets.logoMercantilMark,
                        package: 'ui',
                        height: 28,
                        filterQuality: FilterQuality.high,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Mercantil',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.surface,
                          fontWeight: FontWeight.w600,
                          fontStyle: FontStyle.italic,
                          letterSpacing: 0.15,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Container(
                    width: 1,
                    height: 20,
                    color: AppColors.surface.withValues(alpha: 0.25),
                  ),
                ),
                Expanded(
                  child: Text(
                    productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge?.copyWith(
                      color: AppColors.surface.withValues(alpha: 0.88),
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.15,
                    ),
                  ),
                ),
                Semantics(
                  label: 'Usuario $userInitials',
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.surface.withValues(alpha: 0.95),
                    child: Text(
                      userInitials,
                      style: const TextStyle(
                        color: AppColors.primaryDeep,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
