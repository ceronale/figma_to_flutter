import 'package:crm_api/crm_api.dart';
import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:ui/ui.dart';

import 'app_home.dart';
import 'core/feedback/feedback_sink.dart';
import 'data/app_dependencies.dart';
import 'data/app_scope.dart';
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
  final AppFeedbackController _feedback = AppFeedbackController();
  late final AppDependencies _deps = AppDependencies.fromContainer(
    widget.api,
    feedback: ControllerFeedbackSink(_feedback),
  );

  @override
  void dispose() {
    widget.api.dispose();
    _feedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: _deps,
      child: MaterialApp(
        title: 'Gestión de Negocios DESA',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const AppHome(),
        builder: (context, child) {
          return AppFeedbackHost(
            controller: _feedback,
            child: Stack(
              children: [
                if (child != null) child,
                const Positioned(
                  right: 10,
                  bottom: 10,
                  child: DataSourceDebugBadge(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

