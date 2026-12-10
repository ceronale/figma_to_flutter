import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import 'crm_header.dart';
import 'crm_sidebar.dart';
import 'crm_user_menu.dart';
import 'responsive_scope.dart';

/// Adaptive CRM chrome: drawer &lt; 600; desktop con hamburger para fullscreen.
class CrmShell extends StatefulWidget {
  const CrmShell({
    super.key,
    required this.selected,
    required this.body,
    this.onSelect,
    this.userName = 'Usuario',
    this.userEmail = '',
    this.onSignOut,
  });

  final CrmNavItem selected;
  final Widget body;
  final ValueChanged<CrmNavItem>? onSelect;
  final String userName;
  final String userEmail;
  final VoidCallback? onSignOut;

  @override
  State<CrmShell> createState() => _CrmShellState();
}

class _CrmShellState extends State<CrmShell> {
  /// Desktop/tablet: sidebar visible por defecto.
  bool _navExpanded = true;

  void _toggleNav() => setState(() => _navExpanded = !_navExpanded);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = AppBreakpoints.isCompact(constraints.maxWidth);
        final medium = AppBreakpoints.isMedium(constraints.maxWidth);

        final content = ContentMaxWidth(
          child: PageFadeBody(
            child: KeyedSubtree(
              key: ValueKey(widget.selected),
              child: widget.body,
            ),
          ),
        );

        if (compact) {
          return Scaffold(
            backgroundColor: AppColors.surfaceMuted,
            appBar: AppBar(
              backgroundColor: AppColors.primaryDeep,
              foregroundColor: AppColors.surface,
              title: const Text(
                'Mercantil · Gestión de Negocios DESA',
                style: TextStyle(fontSize: 14),
              ),
              actions: [
                CrmUserMenu(
                  name: widget.userName,
                  email: widget.userEmail,
                  onSignOut: widget.onSignOut,
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
            ),
            drawer: Drawer(
              child: SafeArea(
                child: CrmSidebar(
                  selected: widget.selected,
                  width: double.infinity,
                  onSelect: (item) {
                    Navigator.of(context).maybePop();
                    widget.onSelect?.call(item);
                  },
                ),
              ),
            ),
            body: content,
          );
        }

        return Scaffold(
          backgroundColor: AppColors.surfaceMuted,
          body: Column(
            children: [
              CrmHeader(
                userName: widget.userName,
                userEmail: widget.userEmail,
                onSignOut: widget.onSignOut,
                navExpanded: _navExpanded,
                onToggleNav: _toggleNav,
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_navExpanded)
                      CrmSidebar(
                        selected: widget.selected,
                        onSelect: widget.onSelect,
                        width: medium ? 72 : 220,
                        compact: medium,
                      ),
                    Expanded(child: content),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
