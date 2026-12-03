import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../data/crm_api_scope.dart';
import '../../data/repositories/resumen_app_repository.dart';

/// Resumen — KPIs + embudo desde API.
class ResumenPage extends StatefulWidget {
  const ResumenPage({
    super.key,
    this.snapshot,
  });

  /// Snapshot inyectado (solo tests). En producción queda null → API.
  final ResumenSnapshot? snapshot;

  @override
  State<ResumenPage> createState() => _ResumenPageState();
}

class _ResumenPageState extends State<ResumenPage> {
  bool _loading = true;
  bool _error = false;
  String? _errorMessage;
  ResumenSnapshot? _data;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
      _errorMessage = null;
    });

    final injected = widget.snapshot;
    if (injected != null) {
      if (!mounted) return;
      setState(() {
        _data = injected;
        _loading = false;
      });
      return;
    }

    final container = CrmApiScope.maybeOf(context);
    if (container == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
        _errorMessage = 'Sin conexión API';
      });
      return;
    }

    final result = await ResumenAppRepository(container).load();
    if (!mounted) return;
    result.when(
      ok: (snap) => setState(() {
        _data = snap;
        _loading = false;
      }),
      err: (e) => setState(() {
        _loading = false;
        _error = true;
        _errorMessage = e.toString();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CrmPageFrame(
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CrmPageTitle(),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Resumen',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (_data != null)
                Text(
                  _data!.periodoLabel,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ],
      ),
      child: _loading
          ? const CrmLoading(message: 'Cargando resumen…')
          : _error
              ? CrmErrorState(
                  subtitle: _errorMessage,
                  onRetry: _load,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _KpiStrip(items: _data!.kpis),
                    const SizedBox(height: AppSpacing.xxl),
                    Expanded(
                      child: SingleChildScrollView(
                        child: ScrollableTableHost(
                          minWidth: 900,
                          child: FunnelTable(rows: _data!.funnel),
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
