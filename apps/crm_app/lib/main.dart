import 'package:crm_api/crm_api.dart';
import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'app_home.dart';
import 'data/crm_api_scope.dart';
import 'debug/data_source_badge.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Expone el árbol a lectores/browser automation (QA web).
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }
  final api = CrmApiContainer.fromEnvironment();
  runApp(CrmApp(api: api));
}

class CrmApp extends StatefulWidget {
  const CrmApp({super.key, required this.api});

  final CrmApiContainer api;

  @override
  State<CrmApp> createState() => _CrmAppState();
}

class _CrmAppState extends State<CrmApp> {
  @override
  void dispose() {
    widget.api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CrmApiScope(
      container: widget.api,
      child: MaterialApp(
        title: 'Gestión de Negocios DESA',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const AppHome(),
        builder: (context, child) {
          return Stack(
            children: [
              if (child != null) child,
              const Positioned(
                right: 10,
                bottom: 10,
                child: DataSourceDebugBadge(),
              ),
            ],
          );
        },
      ),
    );
  }
}

