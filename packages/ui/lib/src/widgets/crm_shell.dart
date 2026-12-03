import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import 'crm_header.dart';
import 'crm_sidebar.dart';
import 'responsive_scope.dart';

/// Adaptive CRM chrome: drawer &lt; 600, rail/sidebar ≥ 600.
class CrmShell extends StatelessWidget {
  const CrmShell({
    super.key,
    required this.selected,
    required this.body,
    this.onSelect,
  });

  final CrmNavItem selected;
  final Widget body;
  final ValueChanged<CrmNavItem>? onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = AppBreakpoints.isCompact(constraints.maxWidth);
        final medium = AppBreakpoints.isMedium(constraints.maxWidth);

        final content = ContentMaxWidth(
          child: PageFadeBody(
            child: KeyedSubtree(
              key: ValueKey(selected),
              child: body,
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
            ),
            drawer: Drawer(
              child: SafeArea(
                child: CrmSidebar(
                  selected: selected,
                  width: double.infinity,
                  onSelect: (item) {
                    Navigator.of(context).maybePop();
                    onSelect?.call(item);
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
              const CrmHeader(),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CrmSidebar(
                      selected: selected,
                      onSelect: onSelect,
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
