import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/agenda_models.dart';
import '../utils/app_input.dart';
import 'app_close_button.dart';
import 'app_overlay_focus.dart';
import 'app_primary_button.dart';
import 'app_searchable_select.dart';
import 'app_secondary_button.dart';
import 'app_select_field.dart';
import 'app_text_field.dart';
import 'modal_scroll_view.dart';
import 'responsive_scope.dart';

/// Panel derecho — crear o editar cita.
class AgendaReservePanel extends StatefulWidget {
  const AgendaReservePanel({
    super.key,
    required this.initialDay,
    this.initialHour = 9,
    this.editingEvent,
    this.clients = const [],
    this.existingEvents = const [],
    this.onClose,
    this.onConfirm,
    this.now,
  });

  final DateTime initialDay;
  final int initialHour;

  /// Si no es null, el panel edita esa cita en lugar de crear una nueva.
  final AgendaEvent? editingEvent;

  final List<AppSearchableOption<String>> clients;

  /// Eventos existentes para validar solape de horario al crear/editar.
  final List<AgendaEvent> existingEvents;
  final VoidCallback? onClose;

  /// Reloj (inyectable en tests). Por defecto, la hora actual.
  final DateTime? now;

  /// Puede devolver un Future: mientras dura, el botón queda bloqueado.
  final dynamic Function(AgendaEventDraft draft)? onConfirm;

  bool get isEditing => editingEvent != null;

  @override
  State<AgendaReservePanel> createState() => _AgendaReservePanelState();
}

class _AgendaReservePanelState extends State<AgendaReservePanel> {
  late final AgendaEvent? _editing = widget.editingEvent;

  late final String? _initialClient = () {
    final editing = widget.editingEvent;
    if (editing == null) return null; // Crear: cliente en blanco
    final cod = editing.codGrupo;
    if (cod != null && widget.clients.any((c) => c.value == cod)) {
      return cod;
    }
    final byLabel = widget.clients
        .where((c) => c.label == editing.clientName)
        .map((c) => c.value);
    if (byLabel.isNotEmpty) return byLabel.first;
    return cod ?? editing.clientName;
  }();

  late final DateTime _initialDay = AgendaDate.dateOnly(
    _editing?.start ?? widget.initialDay,
  );
  late final int _initialStartHour =
      (_editing?.start.hour ?? widget.initialHour).clamp(8, 16);
  late final int _initialEndHour = () {
    final editing = widget.editingEvent;
    if (editing != null) {
      final h = editing.end.hour;
      if (h > _initialStartHour) return h.clamp(9, 17);
    }
    return (_initialStartHour + 1).clamp(9, 17);
  }();
  late final String _initialTopic = () {
    final topic = widget.editingEvent?.topic.trim() ?? '';
    return topic.isNotEmpty ? topic : 'Seguimiento comercial';
  }();
  late final String _initialNotes = _editing?.notes ?? '';

  late String? _client = _initialClient;
  late DateTime _day = _initialDay;
  late int _startHour = _initialStartHour;
  late int _endHour = _initialEndHour;
  late final TextEditingController _topicCtrl =
      TextEditingController(text: _initialTopic);
  late final TextEditingController _notesCtrl =
      TextEditingController(text: _initialNotes);
  String? _error;
  bool _attempted = false;

  @override
  void initState() {
    super.initState();
    _topicCtrl.addListener(_onFieldChanged);
    _notesCtrl.addListener(_onFieldChanged);
  }

  @override
  void dispose() {
    _topicCtrl
      ..removeListener(_onFieldChanged)
      ..dispose();
    _notesCtrl
      ..removeListener(_onFieldChanged)
      ..dispose();
    super.dispose();
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges =>
      _client != _initialClient ||
      !AgendaDate.isSameDay(_day, _initialDay) ||
      _startHour != _initialStartHour ||
      _endHour != _initialEndHour ||
      _topicCtrl.text.trim() != _initialTopic ||
      _notesCtrl.text.trim() != _initialNotes;

  String? get _clientError =>
      _attempted ? AppInput.validateSelect(_client) : null;
  String? get _topicError => AppInput.validate(
        AppInputKind.text,
        _topicCtrl.text,
        required: _attempted,
      );
  String? get _notesError => AppInput.validate(
        AppInputKind.comments,
        _notesCtrl.text,
      );

  bool get _fieldsValid =>
      AppInput.validateSelect(_client) == null &&
      AppInput.validate(
            AppInputKind.text,
            _topicCtrl.text,
            required: true,
          ) ==
          null &&
      AppInput.validate(AppInputKind.comments, _notesCtrl.text) == null;

  bool get _canSubmit {
    // Errores de campo se muestran al pulsar; aquí solo bloquea editar sin cambios.
    if (widget.isEditing) return _hasChanges;
    return true;
  }

  bool _slotTaken({required DateTime day, required int hour}) {
    final editingId = widget.editingEvent?.id;
    return widget.existingEvents.any(
      (e) =>
          e.id != editingId &&
          e.isSameDay(day) &&
          e.startsAtHour(hour),
    );
  }

  bool _saving = false;

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _attempted = true;
      _error = null;
    });
    if (!_fieldsValid) return;
    if (widget.isEditing && !_hasChanges) return;
    if (_endHour <= _startHour) {
      setState(() => _error = 'La hora fin debe ser posterior al inicio.');
      return;
    }
    final changedSlot = !widget.isEditing ||
        !AgendaDate.isSameDay(_day, _initialDay) ||
        _startHour != _initialStartHour;
    final start = DateTime(_day.year, _day.month, _day.day, _startHour);
    if (changedSlot && AgendaDate.isPast(start, widget.now ?? DateTime.now())) {
      setState(
        () => _error =
            'No se puede agendar en una fecha u hora que ya pasó. Elige otra.',
      );
      return;
    }
    if (_slotTaken(day: _day, hour: _startHour)) {
      setState(
        () => _error =
            'Ya existe una cita a las ${AgendaDate.hourLabel(_startHour)}. Elige otra hora.',
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final dynamic r = widget.onConfirm?.call(
        AgendaEventDraft(
          start: DateTime(_day.year, _day.month, _day.day, _startHour),
          end: DateTime(_day.year, _day.month, _day.day, _endHour),
          clientName: _client!.trim(),
          topic: _topicCtrl.text.trim(),
          notes: _notesCtrl.text.trim(),
        ),
      );
      if (r is Future) await r;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dayChoices = AgendaDate.weekDays(AgendaDate.weekStart(_day));
    final editing = widget.isEditing;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          widget.onClose?.call();
        },
      },
      child: AppOverlayFocus(
        child: OverlayMotion(
          slideFromRight: true,
          child: Material(
            elevation: 8,
            color: AppColors.surface,
            child: SizedBox(
              width: 380,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                editing ? 'Editar cita' : 'Reserva de cita',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                editing
                                    ? 'Actualiza fecha, hora o cliente'
                                    : 'Completa los datos de la cita',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        AppCloseButton(onPressed: widget.onClose),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    Expanded(
                      child: ModalScrollView(
                        children: [
                          AppSearchableSelect<String>(
                            label: 'Cliente',
                            value: _client,
                            options: widget.clients,
                            searchHint: 'Nombre, apellido o cédula/RIF',
                            errorText: _clientError,
                            onChanged: (v) => setState(() {
                              _client = v;
                              _error = null;
                            }),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppSelectField<DateTime>(
                            label: 'Fecha',
                            value: dayChoices.firstWhere(
                              (d) => AgendaDate.isSameDay(d, _day),
                              orElse: () => dayChoices.first,
                            ),
                            items: [
                              for (final d in dayChoices)
                                DropdownMenuItem(
                                  value: d,
                                  child: Text(AgendaDate.longDate(d)),
                                ),
                            ],
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() {
                                _day = AgendaDate.dateOnly(v);
                                _error = null;
                              });
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: AppSelectField<int>(
                                  label: 'Inicio',
                                  value: _startHour,
                                  items: [
                                    for (final h in AgendaDate.hours)
                                      DropdownMenuItem(
                                        value: h,
                                        child: Text(AgendaDate.hourLabel(h)),
                                      ),
                                  ],
                                  onChanged: (v) {
                                    if (v == null) return;
                                    setState(() {
                                      _startHour = v;
                                      if (_endHour <= _startHour) {
                                        _endHour =
                                            (_startHour + 1).clamp(9, 17);
                                      }
                                      _error = null;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppSelectField<int>(
                                  label: 'Fin',
                                  value: _endHour,
                                  items: [
                                    for (final h in [
                                      ...AgendaDate.hours
                                          .where((h) => h > _startHour),
                                      17,
                                    ])
                                      DropdownMenuItem(
                                        value: h,
                                        child: Text(AgendaDate.hourLabel(h)),
                                      ),
                                  ],
                                  onChanged: (v) {
                                    if (v == null) return;
                                    setState(() {
                                      _endHour = v;
                                      _error = null;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            label: 'Motivo / tema',
                            kind: AppInputKind.text,
                            controller: _topicCtrl,
                            errorText: _topicError,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            label: 'Notas adicionales (opcional)',
                            kind: AppInputKind.comments,
                            controller: _notesCtrl,
                            errorText: _notesError,
                            maxLines: 4,
                            minLines: 3,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Hora fin, motivo y notas aún no se guardan en el servidor: solo se conservan fecha, hora de inicio y cliente.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              _error!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.error),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: AppSecondaryButton(
                            label: 'Cancelar',
                            onPressed: widget.onClose,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: AppPrimaryButton(
                            label:
                                editing ? 'Guardar cambios' : 'Agendar cita',
                            icon: editing
                                ? Icons.save_outlined
                                : Icons.event_available,
                            loading: _saving,
                            onPressed: _canSubmit && !_saving ? _submit : null,
                          ),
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
    );
  }
}
