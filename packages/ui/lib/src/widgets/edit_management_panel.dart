import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/agenda_models.dart';
import '../models/app_feedback.dart';
import '../models/opportunity.dart';
import '../models/status_rules.dart';
import '../utils/app_input.dart';
import 'app_alert.dart';
import 'app_close_button.dart';
import 'app_inline_select.dart';
import 'app_overlay_focus.dart';
import 'app_primary_button.dart';
import 'app_secondary_button.dart';
import 'status_chip.dart';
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
    this.submitErrorTitle,
    this.onDismissError,
    this.statusOptions = const [],
    this.statusEspOptions = const [],
    this.statusTernas = const [],
    this.visitBookedSlots = const [],
    this.now,
  });

  final Opportunity opportunity;
  final List<Opportunity> clientOpportunities;
  final VoidCallback? onClose;

  /// Puede ser async (PATCH API); el panel espera antes de quitar el loading.
  /// `visit` viene con fecha y hora cuando el esp elegido es "Agendado por
  /// visitar" (la visita se crea en la Agenda).
  final Future<void> Function(Opportunity updated, VisitSchedule? visit)?
      onSaveIndividual;
  final Future<void> Function(List<Opportunity> updated)? onSaveBulk;

  /// Error de guardado (ej. 403 API); se muestra dentro del modal.
  final String? submitError;
  final String? submitErrorTitle;
  final VoidCallback? onDismissError;

  /// Catálogo `dim-status` (estatus seleccionables).
  final List<OpportunityStatus> statusOptions;

  /// Catálogo `dim-status-especificos` (grupo de esp por estatus).
  final List<StatusEspChoice> statusEspOptions;

  /// `dim-status-accion-comercial`: combinaciones válidas por acción.
  /// Se usan para preseleccionar un esp que la API acepte.
  final List<StatusTerna> statusTernas;

  /// Horas ya ocupadas en la Agenda (se deshabilitan al elegir hora).
  final List<DateTime> visitBookedSlots;

  /// Reloj inyectable (tests); por defecto ahora.
  final DateTime? now;

  @override
  State<EditManagementPanel> createState() => _EditManagementPanelState();
}

class _EditManagementPanelState extends State<EditManagementPanel> {
  _GestionSection _section = _GestionSection.individual;

  late OpportunityStatus _status = widget.opportunity.status;
  late int? _statusEspId = widget.opportunity.idStatusEsp;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _commentsCtrl;

  late List<Opportunity> _bulkRows =
      List<Opportunity>.of(widget.clientOpportunities);
  OpportunityStatus? _bulkStatus;

  /// Fecha y hora de la visita (solo con esp "Agendado por visitar").
  DateTime? _visitDay;
  int? _visitHour;

  /// Acción con el editor individual abierto (una a la vez; idReg o índice).
  int? _bulkOpenKey;
  int? _bulkEspId;
  bool _loading = false;
  bool _attempted = false;

  /// Combinaciones válidas de la acción (`dim-status-accion-comercial`).
  /// Vacío = no hay datos para esa acción: no se restringe y la API decide.
  Iterable<StatusTerna> _ternasOf(int? idAccion) =>
      widget.statusTernas.where((t) => t.idAccionComerc == idAccion);

  /// Estatus que se pueden elegir para [row]: los de `dim-status` que su acción
  /// permite, más el estatus actual de la fila.
  List<OpportunityStatus> _statusFor(Opportunity row) {
    final allowed = {for (final t in _ternasOf(row.idAccionComerc)) t.idStatus};
    final list = [
      for (final s in widget.statusOptions)
        if (allowed.isEmpty || allowed.contains(s.id)) s,
    ];
    if (!list.contains(row.status)) list.add(row.status);
    return list;
  }

  List<DropdownMenuItem<OpportunityStatus>> _itemsOf(
    Iterable<OpportunityStatus> statuses,
  ) =>
      [
        for (final s in statuses)
          DropdownMenuItem(value: s, child: Text(s.label)),
      ];

  /// Estatus aceptados por todas las acciones del cliente (aplicar a todas).
  List<OpportunityStatus> get _bulkCommonStatuses {
    var common = _statusFor(_bulkRows.first);
    for (final r in _bulkRows.skip(1)) {
      final next = _statusFor(r);
      common = [
        for (final s in common)
          if (next.contains(s)) s
      ];
    }
    return common;
  }

  /// Grupo de esp del estatus (`dim-status-especificos.idStatus`), limitado a
  /// lo que la acción permite para ese estatus cuando hay datos.
  List<StatusEspChoice> _espGroup(int statusId, int? idAccion) {
    final group = [
      for (final e in widget.statusEspOptions)
        if (e.idStatus == statusId) e,
    ];
    final allowed = {
      for (final t in _ternasOf(idAccion))
        if (t.idStatus == statusId) t.idStatusEsp,
    };
    if (allowed.isEmpty) return group;
    return [
      for (final e in group)
        if (allowed.contains(e.id)) e,
    ];
  }

  List<StatusEspChoice> get _espChoices =>
      _espGroup(_status.id, widget.opportunity.idAccionComerc);

  List<DropdownMenuItem<int>> get _espItems => [
        for (final e in _espChoices)
          DropdownMenuItem(value: e.id, child: Text(e.label)),
      ];

  /// Esp para [statusId]: conserva [current] si sigue siendo válido; si no, el
  /// primero permitido. `null` si el estatus no tiene opciones.
  int? _pickEsp(int statusId, int? idAccion, int? current) {
    final group = _espGroup(statusId, idAccion);
    if (group.isEmpty) return null;
    if (current != null && group.any((e) => e.id == current)) return current;
    return group.first.id;
  }

  void _syncEspForStatus() {
    _statusEspId = _pickEsp(
      _status.id,
      widget.opportunity.idAccionComerc,
      _statusEspId,
    );
  }

  /// Esp aceptados por todas las acciones del cliente para [statusId]
  /// (aplicar a todas).
  List<StatusEspChoice> _bulkCommonEsp(int statusId) {
    var common = _espGroup(statusId, _bulkRows.first.idAccionComerc);
    for (final r in _bulkRows.skip(1)) {
      final ids = {for (final e in _espGroup(statusId, r.idAccionComerc)) e.id};
      common = [
        for (final e in common)
          if (ids.contains(e.id)) e
      ];
    }
    return common;
  }

  /// Label del esp [id]: catálogo recibido; si no está, el que ya traía [row].
  String _espLabelOf(int? id, Opportunity row) {
    if (id == null) return '';
    for (final e in widget.statusEspOptions) {
      if (e.id == id) return e.label;
    }
    return id == row.idStatusEsp ? row.statusEspLabel : '';
  }

  /// Fila masiva con nuevo estatus y un esp válido de su grupo: [espId] si la
  /// acción lo permite; si no, el primero permitido.
  Opportunity _bulkWithStatus(
    Opportunity row,
    OpportunityStatus s, {
    int? espId,
  }) {
    final group = _espGroup(s.id, row.idAccionComerc);
    final esp = espId != null && group.any((e) => e.id == espId)
        ? espId
        : _pickEsp(s.id, row.idAccionComerc, null);
    return row.copyWith(
      status: s,
      idStatusEsp: esp,
      clearIdStatusEsp: esp == null,
      statusEspLabel: _espLabelOf(esp, row),
    );
  }

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.opportunity.companyContact);
    _amountCtrl =
        TextEditingController(text: widget.opportunity.amountAchieved);
    _commentsCtrl = TextEditingController(text: widget.opportunity.comments);
    _nameCtrl.addListener(_onFieldChanged);
    _amountCtrl.addListener(_onFieldChanged);
    _commentsCtrl.addListener(_onFieldChanged);
    // No se preselecciona esp al abrir: si la gestión no tiene esp en la BD,
    // guardar solo un comentario no debe mandar un esp que nadie eligió.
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
    return _status != o.status ||
        _statusEspId != o.idStatusEsp ||
        _nameCtrl.text.trim() != o.companyContact ||
        _amountCtrl.text.trim() != o.amountAchieved ||
        _commentsCtrl.text.trim() != o.comments;
  }

  bool get _bulkDirty {
    final original = widget.clientOpportunities;
    if (_bulkRows.length != original.length) return true;
    for (var i = 0; i < _bulkRows.length; i++) {
      if (_bulkRows[i].status != original[i].status ||
          _bulkRows[i].idStatusEsp != original[i].idStatusEsp) {
        return true;
      }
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

  /// Pide agendar al pasar a "Agendado por visitar" (no si ya lo estaba).
  bool get _needsVisit =>
      _statusEspId == StatusRules.visitScheduledEspId &&
      widget.opportunity.idStatusEsp != StatusRules.visitScheduledEspId;

  DateTime get _clock => widget.now ?? DateTime.now();

  /// Próximos 30 días reservables.
  List<DateTime> get _visitDays {
    final today = AgendaDate.dateOnly(_clock);
    return [for (var i = 0; i < 30; i++) today.add(Duration(days: i))];
  }

  bool _hourUnavailable(DateTime day, int hour) {
    final booked = widget.visitBookedSlots.any(
      (s) => AgendaDate.isSameDay(s, day) && s.hour == hour,
    );
    final past = AgendaDate.isSameDay(day, _clock) && hour <= _clock.hour;
    return booked || past;
  }

  String? get _visitDayError => _attempted && _needsVisit && _visitDay == null
      ? 'Elige la fecha de la visita'
      : null;
  String? get _visitHourError =>
      _attempted && _needsVisit && _visitHour == null ? 'Elige la hora' : null;

  VisitSchedule? get _visit {
    if (!_needsVisit || _visitDay == null || _visitHour == null) return null;
    final d = _visitDay!;
    return VisitSchedule(start: DateTime(d.year, d.month, d.day, _visitHour!));
  }

  bool get _individualValid =>
      (!_needsVisit || _visit != null) &&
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
    final status = _bulkStatus!;
    final esp = _bulkEspId;
    setState(() {
      _bulkRows = [
        for (final r in _bulkRows) _bulkWithStatus(r, status, espId: esp),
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
          clearIdStatusEsp: _statusEspId == null,
          statusEspLabel: _espLabelOf(_statusEspId, widget.opportunity),
          companyContact: _nameCtrl.text.trim(),
          amountAchieved: _amountCtrl.text.trim(),
          comments: _commentsCtrl.text.trim(),
        );
        await widget.onSaveIndividual?.call(updated, _visit);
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
                constraints:
                    const BoxConstraints(maxWidth: 520, maxHeight: 720),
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
                        AppAlert(
                          severity: AppFeedbackSeverity.error,
                          title: widget.submitErrorTitle,
                          message: widget.submitError!,
                          onDismiss: widget.onDismissError,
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
          items: _itemsOf(_statusFor(widget.opportunity)),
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
        if (_needsVisit) ...[
          const SizedBox(height: AppSpacing.md),
          _visitSection(context),
        ],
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

  /// Fecha y hora de la visita: aparece al elegir "Agendado por visitar" y
  /// la visita se crea en el calendario de la Agenda al guardar.
  Widget _visitSection(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final day = _visitDay;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadii.borderMd,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_available_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text('Agendar visita', style: textTheme.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Se agregará al calendario de la Agenda al guardar.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          AppSelectField<DateTime>(
            label: 'Fecha de la visita',
            value: day == null
                ? null
                : _visitDays
                    .where((d) => AgendaDate.isSameDay(d, day))
                    .firstOrNull,
            errorText: _visitDayError,
            items: [
              for (final d in _visitDays)
                DropdownMenuItem(
                  value: d,
                  child: Text(AgendaDate.longDate(d)),
                ),
            ],
            onChanged: _loading
                ? null
                : (v) => setState(() {
                      _visitDay = v;
                      final h = _visitHour;
                      if (v != null && h != null && _hourUnavailable(v, h)) {
                        _visitHour = null;
                      }
                    }),
          ),
          const SizedBox(height: AppSpacing.md),
          AppSelectField<int>(
            label: 'Hora',
            value: _visitHour,
            errorText: _visitHourError,
            hint: day == null ? 'Elige primero la fecha' : 'Selecciona...',
            items: [
              for (final h in AgendaDate.hours)
                DropdownMenuItem(
                  value: h,
                  enabled: day == null || !_hourUnavailable(day, h),
                  child: Text(
                    day != null && _hourUnavailable(day, h)
                        ? '${AgendaDate.hourLabel(h)} · no disponible'
                        : AgendaDate.hourLabel(h),
                  ),
                ),
            ],
            onChanged: _loading || day == null
                ? null
                : (v) => setState(() => _visitHour = v),
          ),
        ],
      ),
    );
  }

  /// Campo de selección compacto con etiqueta fija encima (la etiqueta se
  /// repite por fila para que cada select sea inequívoco al leerlo o al
  /// navegar con lector de pantalla).
  Widget _labeledSelect(
    BuildContext context, {
    required String label,
    required Widget select,
    String? semanticLabel,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: semanticLabel ?? label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          select,
        ],
      ),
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

    final bulkEsp = _bulkStatus == null
        ? const <StatusEspChoice>[]
        : _bulkCommonEsp(_bulkStatus!.id);
    final bulkEspValue =
        bulkEsp.any((e) => e.id == _bulkEspId) ? _bulkEspId : null;
    final count = _bulkRows.length;

    return ModalScrollView(
      children: [
        // Con una sola acción no hay nada que aplicar a todas.
        if (count > 1) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: AppRadii.borderMd,
              border:
                  Border.all(color: AppColors.border.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Aplicar a todas ($count acciones)',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _labeledSelect(
                        context,
                        label: 'Estatus para todas',
                        select: AppInlineSelect<OpportunityStatus>(
                          value: _bulkStatus,
                          hint: 'Selecciona…',
                          enabled: !_loading,
                          items: _itemsOf(_bulkCommonStatuses),
                          onChanged: (v) => setState(() {
                            _bulkStatus = v;
                            _bulkEspId = null;
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _labeledSelect(
                        context,
                        label: 'Estatus esp para todas',
                        select: AppInlineSelect<int>(
                          value: bulkEspValue,
                          hint: _bulkStatus == null
                              ? 'Elige un estatus'
                              : (bulkEsp.isEmpty
                                  ? 'Sin opción común'
                                  : 'Selecciona…'),
                          enabled: !_loading && bulkEsp.isNotEmpty,
                          items: [
                            for (final e in bulkEsp)
                              DropdownMenuItem(
                                value: e.id,
                                child: Text(e.label),
                              ),
                          ],
                          onChanged: (v) => setState(() => _bulkEspId = v),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerRight,
                  child: AppSecondaryButton(
                    label: 'Aplicar a todas',
                    icon: Icons.done_all,
                    onPressed: _loading || _bulkStatus == null
                        ? null
                        : _applyBulkStatus,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                count == 1
                    ? 'Acción del cliente'
                    : 'Acciones del cliente ($count)',
                style: textTheme.titleSmall,
              ),
            ),
            if (_bulkChangedCount > 0)
              Text(
                _bulkChangedCount == 1
                    ? '1 con cambios'
                    : '$_bulkChangedCount con cambios',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),

        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < _bulkRows.length; i++) ...[
          if (i > 0) const Divider(height: 1),
          _bulkRowTile(context, i),
        ],
      ],
    );
  }

  bool _bulkRowChanged(int i) {
    final original = widget.clientOpportunities;
    if (i >= original.length) return false;
    return _bulkRows[i].status != original[i].status ||
        _bulkRows[i].idStatusEsp != original[i].idStatusEsp;
  }

  int get _bulkChangedCount => [
        for (var i = 0; i < _bulkRows.length; i++)
          if (_bulkRowChanged(i)) i
      ].length;

  Widget _bulkRowTile(BuildContext context, int i) {
    final textTheme = Theme.of(context).textTheme;
    final row = _bulkRows[i];
    final espGroup = _espGroup(row.status.id, row.idAccionComerc);
    final espValue =
        espGroup.any((e) => e.id == row.idStatusEsp) ? row.idStatusEsp : null;
    final open = _bulkOpenKey == (row.idReg ?? i);
    final changed = _bulkRowChanged(i);
    final espLabel = _espLabelOf(row.idStatusEsp, row);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            row.product,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (changed) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Semantics(
                            label: 'Con cambios',
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusChip(status: row.status, dense: true),
                        Text(
                          espLabel.isEmpty ? 'Sin estatus esp' : espLabel,
                          style: textTheme.bodySmall?.copyWith(
                            color: espLabel.isEmpty
                                ? AppColors.textMuted
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Semantics(
                label: '${open ? 'Cerrar' : 'Personalizar'} · ${row.product}',
                expanded: open,
                child: AppTextButton(
                  label: open ? 'Listo' : 'Personalizar',
                  icon: open ? Icons.expand_less : Icons.tune,
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            final key = row.idReg ?? i;
                            _bulkOpenKey = _bulkOpenKey == key ? null : key;
                          }),
                ),
              ),
            ],
          ),
          if (open) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: AppRadii.borderSm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _labeledSelect(
                      context,
                      label: 'Estatus',
                      semanticLabel: 'Estatus · ${row.product}',
                      select: AppInlineSelect<OpportunityStatus>(
                        value: row.status,
                        enabled: !_loading,
                        items: _itemsOf(_statusFor(row)),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(
                            () => _bulkRows[i] = _bulkWithStatus(row, v),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _labeledSelect(
                      context,
                      label: 'Estatus esp',
                      semanticLabel: 'Estatus esp · ${row.product}',
                      select: AppInlineSelect<int>(
                        value: espValue,
                        hint: espGroup.isEmpty ? 'Sin opciones' : 'Selecciona…',
                        enabled: !_loading && espGroup.isNotEmpty,
                        items: [
                          for (final e in espGroup)
                            DropdownMenuItem(
                              value: e.id,
                              child: Text(e.label),
                            ),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            _bulkRows[i] = row.copyWith(
                              idStatusEsp: v,
                              statusEspLabel: _espLabelOf(v, row),
                            );
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
