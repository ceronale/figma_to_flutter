import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Avatar del oficial con menú: nombre, correo y "Cerrar sesión".
class CrmUserMenu extends StatelessWidget {
  const CrmUserMenu({
    super.key,
    required this.name,
    this.email = '',
    this.onSignOut,
  });

  final String name;
  final String email;
  final VoidCallback? onSignOut;

  /// Iniciales (máx. 2) a partir del nombre; "?" si está vacío.
  static String initialsOf(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final avatar = CircleAvatar(
      radius: 15,
      backgroundColor: AppColors.surface.withValues(alpha: 0.95),
      child: Text(
        initialsOf(name),
        style: const TextStyle(
          color: AppColors.primaryDeep,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    if (onSignOut == null) {
      return Semantics(label: 'Usuario $name', child: avatar);
    }
    return PopupMenuButton<String>(
      tooltip: 'Cuenta de $name',
      offset: const Offset(0, 44),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.borderMd),
      color: AppColors.surface,
      onSelected: (v) {
        if (v == 'signout') onSignOut?.call();
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              if (email.isNotEmpty) Text(email, style: textTheme.bodySmall),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'signout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18, color: AppColors.textSecondary),
              SizedBox(width: AppSpacing.sm),
              Text('Cerrar sesión'),
            ],
          ),
        ),
      ],
      child: Semantics(
        button: true,
        label: 'Cuenta de $name',
        excludeSemantics: true,
        child: Padding(padding: const EdgeInsets.all(4), child: avatar),
      ),
    );
  }
}
