import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/opportunity.dart';
import '../utils/app_input.dart';
import 'app_close_button.dart';
import 'app_inline_select.dart';
import 'app_overlay_focus.dart';
import 'app_primary_button.dart';
import 'app_secondary_button.dart';
import 'app_section_tabs.dart';
import 'app_select_field.dart';
import 'app_text_button.dart';
import 'app_text_field.dart';
import 'modal_scroll_view.dart';
import 'responsive_scope.dart';

enum _GestionSection { individual, masiva }

/// Edición de gestión individual + gestión masiva (acciones comerciales).
class EditManagementPanel extends StatefulWidget {
  const EditManagementPanel({
    super.key,
    required this.opportunity,
    required this.clientOpportunities,
    this.onClose,
    this.onSaveIndividual,
    this.onSaveBulk,
    this.submitError,
    this.statusEspOptions = const [],
    this.accionStatusTernas = const [],
  });

  final Opportunity opportunity;
  final List<Opportunity> clientOpportunities;
  final VoidCallback? onClose;
  /// Puede ser async (PATCH API); el panel espera antes de quitar el loading.
  final Future<void> Function(Opportunity updated)? onSaveIndividual;
  final Future<void> Function(List<Opportunity> updated)? onSaveBulk;
  /// Error de guardado (ej. 403 API); se muestra dentro del modal.
  final String? submitError;
  /// Catálogo `dim-status-especificos` (labels).
  final List<StatusEspChoice> statusEspOptions;
  /// Filas de `dim-status-accion-comercial` para la acción del registro:
  /// `(idStatus, idStatusEsp)`. Si hay datos, solo se ofrecen esas ternas.
  final List<(int idStatus, int idStatusEsp)> accionStatusTernas;

  @override
  State<EditManagementPanel> createState() => _EditManagementPanelState();
}

class _EditManagementPanelState extends State<EditManagementPanel> {
  _GestionSection _section = _GestionSection.individual;

  late OpportunityStatus _status = _canonical(widget.opportunity.status);
  late int? _statusEspId = widget.opportunity.idStatusEsp;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _commentsCtrl;

  late List<Opportunity> _bulkRows = [
    for (final r in widget.clientOpportunities)
      r.status == OpportunityStatus.negociacion
          ? r.copyWith(status: OpportunityStatus.enAnalisis)
          : r,
  ];
  OpportunityStatus? _bulkStatus;
  bool _loading = false;
  bool _attempted = false;

  static OpportunityStatus _canonical(OpportunityStatus s) =>
      s == OpportunityStatus.negociacion ? OpportunityStatus.enAnalisis : s;

  List<DropdownMenuItem<OpportunityStatus>> get _statusItems => [
        for (final s in OpportunityStatusLabel.apiStatuses)
          DropdownMenuItem(value: s, child: Text(s.label)),
      ];

  List<StatusEspChoice> get _espChoices {
    final sid = _status.apiId;
    final ternas = widget.accionStatusTernas;
    if (ternas.isNotEmpty) {
      final allowedEsp = {
        for (final t in ternas)
          if (t.$1 == sid) t.$2,
      };
      return [
        for (final e in widget.statusEspOptions)
          if (e.idStatus == sid && allowedEsp.contains(e.id)) e,
      ];
    }
    // Sin tabla intermedia cargada: solo por padre idStatus.
    return [
      for (final e in widget.statusEspOptions)
        if (e.idStatus == sid) e,
    ];
  }

  List<DropdownMenuItem<int>> get _espItems => [
        for (final e in _espChoices)
          DropdownMenuItem(value: e.id, child: Text(e.label)),
      ];

  void _syncEspForStatus() {
    final choices = _espChoices;
    if (choices.isEmpty) {
      _statusEspId = null;
      return;
    }
    if (_statusEspId != null &&
        choices.any((e) => e.id == _statusEspId)) {
      return;
    }
    _statusEspId = choices.first.id;
  }

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.opportunity.companyContact);
    _amountCtrl = TextEditingController(text: widget.opportunity.amountAchieved);
    _commentsCtrl = TextEditingController(text: widget.opportunity.comments);
    _nameCtrl.addListener(_onFieldChanged);
    _amountCtrl.addListener(_onFieldChanged);
    _commentsCtrl.addListener(_onFieldChanged);
    _syncEspForStatus();
  }

  @override
  void dispose() {
    _nameCtrl
      ..removeListener(_onFieldChanged)
      ..dispose();
    _amountCtrl
      ..removeListener(_onFieldChanged)
      ..dispose();
    _commentsCtrl
      ..removeListener(_onFieldChanged)
      ..dispose();
    super.dispose();
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _individualDirty {
    final o = widget.opportunity;
    return _status != _canonical(o.status) ||
        _statusEspId != o.idStatusEsp ||
        _nameCtrl.text.trim() != o.companyContact ||
        _amountCtrl.text.trim() != o.amountAchieved ||
        _commentsCtrl.text.trim() != o.comments;
  }

  bool get _bulkDirty {
    final original = widget.clientOpportunities;
    if (_bulkRows.length != original.length) return true;
    for (var i = 0; i < _bulkRows.length; i++) {
      if (_bulkRows[i].status != _canonical(original[i].status)) return true;
    }
    return false;
  }

  bool get _hasChanges =>
      _section == _GestionSection.individual ? _individualDirty : _bulkDirty;

  String? get _nameError => AppInput.validate(
        AppInputKind.personName,
        _nameCtrl.text,
        required: _attempted,
      );
  String? get _amountError => AppInput.validate(
        AppInputKind.amount,
        _amountCtrl.text,
      );
  String? get _commentsError => AppInput.validate(
        AppInputKind.comments,
        _commentsCtrl.text,
      );

  bool get _individualValid =>
      AppInput.validate(
            AppInputKind.personName,
            _nameCtrl.text,
            required: true,
          ) ==
          null &&
      AppInput.validate(AppInputKind.amount, _amountCtrl.text) == null &&
      AppInput.validate(AppInputKind.comments, _commentsCtrl.text) == null;

  void _applyBulkStatus() {
    if (_bulkStatus == null) return;
    setState(() {
      _bulkRows = [
        for (final r in _bulkRows) r.copyWith(status: _bulkStatus!),
      ];
    });
  }

  Future<void> _submit() async {
    if (!_hasChanges) return;
    if (_section == _GestionSection.individual) {
      setState(() => _attempted = true);
      if (!_individualValid) return;
    }
    setState(() => _loading = true);
    try {
      if (_section == _GestionSection.individual) {
        final updated = widget.opportunity.copyWith(
          status: _status,
          idStatusEsp: _statusEspId,
          companyContact: _nameCtrl.text.trim(),
          amountAchieved: _amountCtrl.text.trim(),
          comments: _commentsCtrl.text.trim(),
        );
        await widget.onSaveIndividual?.call(updated);
      } else {
        await widget.onSaveBulk?.call(_bulkRows);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!_loading) widget.onClose?.call();
        },
      },
      child: AppOverlayFocus(
        child: Material(
          color: AppColors.textPrimary.withValues(alpha: 0.45),
          child: Center(
            child: OverlayMotion(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
                child: Container(
                  margin: const EdgeInsets.all(AppSpacing.xl),
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadii.borderMd,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Editar gestión',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          AppCloseButton(
                            onPressed: _loading ? null : widget.onClose,
                          ),
                        ],
                      ),
                      Text(
                        '${widget.opportunity.clientName} (${widget.opportunity.clientId})',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppSectionTabs(
                        labels: const ['Esta gestión', 'Gestión masiva'],
                        selectedIndex: _section.index,
                        enabled: !_loading,
                        onSelected: (i) => setState(
                          () => _section = _GestionSection.values[i],
                        ),
                      ),
                      const Divider(height: AppSpacing.xxl),
                      Expanded(
                        child: _section == _GestionSection.individual
                            ? _individualForm(context)
                            : _masivaForm(context),
                      ),
                      if (widget.submitError != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          widget.submitError!,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.accent),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AppSecondaryButton(
                            label: 'Cancelar',
                            onPressed: _loading ? null : widget.onClose,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          AppPrimaryButton(
                            label: 'Guardar',
                            icon: Icons.save_outlined,
                            loading: _loading,
                            onPressed:
                                _loading || !_hasChanges ? null : _submit,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _individualForm(BuildContext context) {
    return ModalScrollView(
      children: [
        Text(
          'Acción: ${widget.opportunity.product}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        AppSelectField<OpportunityStatus>(
          label: 'Estatus',
          value: _status,
          items: _statusItems,
          onChanged: _loading
              ? null
              : (v) {
                  if (v == null) return;
                  setState(() {
                    _status = v;
                    _syncEspForStatus();
                  });
                },
        ),
        const SizedBox(height: AppSpacing.md),
        AppSelectField<int>(
          label: 'Estatus esp',
          value: _statusEspId != null &&
                  _espChoices.any((e) => e.id == _statusEspId)
              ? _statusEspId
              : null,
          items: _espItems,
          hint: _espItems.isEmpty
              ? 'Sin opciones para este estatus'
              : 'Selecciona...',
          onChanged: _loading || _espItems.isEmpty
              ? null
              : (v) {
                  if (v != null) setState(() => _statusEspId = v);
                },
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Nombre de contacto',
          hint: 'Contacto en la empresa',
          kind: AppInputKind.personName,
          controller: _nameCtrl,
          enabled: !_loading,
          errorText: _nameError,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Monto logrado',
          kind: AppInputKind.amount,
          controller: _amountCtrl,
          enabled: !_loading,
          errorText: _amountError,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Comentarios',
          kind: AppInputKind.comments,
          controller: _commentsCtrl,
          enabled: !_loading,
          errorText: _commentsError,
          maxLines: 4,
          minLines: 3,
        ),
      ],
    );
  }

  Widget _masivaForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (_bulkRows.isEmpty) {
      return Text(
        'No hay acciones comerciales para este cliente.',
        style: textTheme.bodySmall,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ajusta el estatus de cada acción, o elige uno y aplícalo a todas.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: AppInlineSelect<OpportunityStatus>(
                value: _bulkStatus,
                hint: 'Estatus para todas',
                enabled: !_loading,
                items: _statusItems,
                onChanged: (v) => setState(() => _bulkStatus = v),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppTextButton(
              label: 'Aplicar',
              onPressed:
                  _loading || _bulkStatus == null ? null : _applyBulkStatus,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const Divider(height: 1),
        Expanded(
          child: ModalScrollbar(
            builder: (controller, padding) => ListView.separated(
            controller: controller,
            padding: padding,
            itemCount: _bulkRows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final row = _bulkRows[i];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        row.product,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    AppInlineSelect<OpportunityStatus>(
                      value: row.status,
                      width: 188,
                      enabled: !_loading,
                      items: _statusItems,
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _bulkRows[i] = row.copyWith(status: v);
                        });
                      },
                    ),
                  ],
                ),
              );
            },
            ),
          ),
        ),
      ],
    );
  }
}
