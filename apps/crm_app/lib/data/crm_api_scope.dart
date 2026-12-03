import 'package:crm_api/crm_api.dart';
import 'package:flutter/widgets.dart';

import 'repositories/oportunidades_app_repository.dart';

/// Inherited access to sistematica data layer.
class CrmApiScope extends InheritedWidget {
  const CrmApiScope({
    super.key,
    required this.container,
    required super.child,
  });

  final CrmApiContainer container;

  static CrmApiContainer of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<CrmApiScope>();
    assert(scope != null, 'CrmApiScope not found in tree');
    return scope!.container;
  }

  static CrmApiContainer? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CrmApiScope>()?.container;

  static OportunidadesAppRepository oportunidades(BuildContext context) {
    return OportunidadesAppRepository(container: of(context));
  }

  @override
  bool updateShouldNotify(CrmApiScope oldWidget) =>
      oldWidget.container != container;
}
