import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import 'data/app_scope.dart';
import 'features/agenda/agenda_page.dart';
import 'features/negocios_activos/negocios_activos_page.dart';
import 'features/negocios_logrados/negocios_logrados_page.dart';
import 'features/resumen/resumen_page.dart';

class AppHome extends StatefulWidget {
  const AppHome({super.key});

  @override
  State<AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<AppHome> {
  CrmNavItem _nav = CrmNavItem.negociosActivos;
  int _negociosKey = 0;
  NegociosActivosUiState _negociosSeed = NegociosActivosUiState.listDefault;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final user = deps.session.current;
    return CrmShell(
      userName: user.displayName.isEmpty ? 'Usuario' : user.displayName,
      userEmail: user.userId,
      onSignOut: deps.onSignOut,
      selected: _nav,
      onSelect: (item) => setState(() {
        _nav = item;
        if (item == CrmNavItem.negociosActivos) {
          _negociosSeed = NegociosActivosUiState.listDefault;
          _negociosKey++;
        }
      }),
      body: switch (_nav) {
        CrmNavItem.resumen => const ResumenPage(),
        CrmNavItem.negociosActivos => NegociosActivosPage(
            key: ValueKey(_negociosKey),
            initialState: _negociosSeed,
            embedded: true,
          ),
        CrmNavItem.negociosLogrados => const NegociosLogradosPage(),
        CrmNavItem.agenda => const AgendaPage(),
      },
    );
  }
}
