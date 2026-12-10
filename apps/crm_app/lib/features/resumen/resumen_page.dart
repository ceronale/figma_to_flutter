import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../data/app_scope.dart';
import 'resumen_view_model.dart';

/// Resumen — KPIs + embudo desde API.
class ResumenPage extends StatefulWidget {
  const ResumenPage({super.key});

  @override
  State<ResumenPage> createState() => _ResumenPageState();
}

class _ResumenPageState extends State<ResumenPage> {
  ResumenViewModel? _vm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_vm != null) return;
    _vm = ResumenViewModel(resumen: AppScope.of(context).resumen)
      ..addListener(_onVm)
      ..load();
  }

  void _onVm() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _vm?.removeListener(_onVm);
    _vm?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm!;
    final data = vm.data;
    return CrmPageFrame(
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CrmPageTitle(),
          const SizedBox(height: AppSpacing.md),
          CrmPageToolbar(
            title: 'Resumen',
            actions: [
              if (data != null)
                Text(
                  data.periodoLabel,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ],
      ),
      child: vm.loading
          ? const CrmLoading(message: 'Cargando resumen…')
          : vm.hasError
              ? CrmErrorState(
                  title: vm.errorTitle ?? 'No se pudo cargar',
                  subtitle: vm.errorMessage,
                  onRetry: vm.load,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _KpiStrip(items: data!.kpis),
                    const SizedBox(height: AppSpacing.xxl),
                    Expanded(
                      child: SingleChildScrollView(
                        child: FunnelTable(
                          rows: data.funnel,
                          columns: data.columns,
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _KpiStrip extends StatelessWidget {
  const _KpiStrip({required this.items});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 900) {
          return Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.lg,
            children: [
              for (final item in items)
                SizedBox(
                  width: c.maxWidth < 520
                      ? c.maxWidth
                      : (c.maxWidth - AppSpacing.lg) / 2,
                  child: _KpiTile(label: item.$1, value: item.$2),
                ),
            ],
          );
        }
        return Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.lg),
              KpiCard(label: items[i].$1, value: items[i].$2),
            ],
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return KpiCard(label: label, value: value);
  }
}
