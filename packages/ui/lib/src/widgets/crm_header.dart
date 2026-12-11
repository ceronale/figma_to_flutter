import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import 'crm_brand_assets.dart';
import 'crm_user_menu.dart';

/// Barra superior elegante: menú + marca Mercantil + producto + usuario.
class CrmHeader extends StatelessWidget {
  const CrmHeader({
    super.key,
    this.productName = 'Gestión de Negocios DESA',
    this.userName = 'Usuario',
    this.userEmail = '',
    this.onSignOut,
    this.navExpanded = true,
    this.onToggleNav,
    this.showUser = true,
  });

  /// `false` en el login: aún no hay usuario.
  final bool showUser;

  final String productName;
  final String userName;
  final String userEmail;

  /// Si no es null, el avatar abre un menú con "Cerrar sesión".
  final VoidCallback? onSignOut;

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
                  excludeSemantics: true,
                  child: Image.asset(
                    CrmBrandAssets.logoMercantilFull,
                    package: 'ui',
                    height: 30,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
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
                if (showUser)
                  CrmUserMenu(
                    name: userName,
                    email: userEmail,
                    onSignOut: onSignOut,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
