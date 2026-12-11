import 'dart:async';

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_feedback.dart';
import '../utils/app_input.dart';
import 'app_alert.dart';
import 'app_close_button.dart';
import 'app_overlay_focus.dart';
import 'app_primary_button.dart';
import 'app_secondary_button.dart';
import 'app_select_field.dart';
import 'app_text_field.dart';
import 'modal_scroll_view.dart';
import 'responsive_scope.dart';

class AddProspectDraft {
  const AddProspectDraft({
    required this.clientId,
    required this.clientName,
    required this.contactType,
    required this.product,
    required this.contactName,
    this.comments = '',
  });

  final String clientId;
  final String clientName;
  final String contactType;
  final String product;
  final String contactName;
  final String comments;
}

/// Hint de validación de cliente (API `GET /clientes?idClte=`).
class AddProspectClientHint {
  const AddProspectClientHint({
    required this.clientId,
    required this.clientName,
    this.exists = false,
    this.codGrupo,
    this.failed = false,
  });

  final String clientId;
  final String clientName;
  final bool exists;
  final String? codGrupo;

  /// La consulta falló (red/servidor): no se sabe si el cliente existe.
  final bool failed;
}

class AddProspectModal extends StatefulWidget {
  const AddProspectModal({
    super.key,
    this.onClose,
    this.onSubmit,
    this.onLookupClient,
    this.submitError,
    this.submitErrorTitle,
    this.onDismissError,
    this.productOptions = const [],
    this.contactTypeOptions = const [],
  });

  final VoidCallback? onClose;
  /// Puede devolver un Future: el botón sigue bloqueado hasta que termine
  /// (evita guardar dos veces con doble clic).
  final dynamic Function(AddProspectDraft draft)? onSubmit;
  final Future<AddProspectClientHint?> Function(String clientId)? onLookupClient;
  final String? submitError;
  final String? submitErrorTitle;
  final VoidCallback? onDismissError;
  final List<String> productOptions;
  final List<String> contactTypeOptions;

  @override
  State<AddProspectModal> createState() => _AddProspectModalState();
}

class _AddProspectModalState extends State<AddProspectModal> {
  final _rifCtrl = TextEditingController();
  final _clientNameCtrl = TextEditingController();
  final _contactNameCtrl = TextEditingController();
  final _commentsCtrl = TextEditingController();

  String? _contactType;
  String? _product;
  bool _loading = false;
  bool _lookingUp = false;
  String? _lookupHint;
  bool _lookupFound = false;
  bool _lookupFailed = false;

  /// Cliente ya registrado: su nombre viene de la cartera y no se edita.
  bool _nameLocked = false;
  bool _attempted = false;

  /// Búsqueda automática del cliente al terminar de escribir el RIF/cédula.
  Timer? _lookupTimer;
  String _lastRif = '';
  String _lastLookedUp = '';
  int _lookupSeq = 0;

  /// Nombre puesto por la búsqueda (se reemplaza si el RIF cambia).
  String? _autoName;

  @override
  void initState() {
    super.initState();
    _rifCtrl.addListener(_onRifChanged);
    _clientNameCtrl.addListener(_onFieldChanged);
    _contactNameCtrl.addListener(_onFieldChanged);
    _commentsCtrl.addListener(_onFieldChanged);
  }

  @override
  void dispose() {
    _lookupTimer?.cancel();
    _rifCtrl
      ..removeListener(_onRifChanged)
      ..dispose();
    _clientNameCtrl
      ..removeListener(_onFieldChanged)
      ..dispose();
    _contactNameCtrl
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

  bool get _rifValid =>
      AppInput.validate(AppInputKind.rif, _rifCtrl.text, required: true) ==
      null;

  void _onRifChanged() {
    _onFieldChanged();
    final rif = _rifCtrl.text.trim().toUpperCase();
    if (rif == _lastRif) return;
    _lastRif = rif;
    _lookupTimer?.cancel();
    _lookupSeq++; // descarta respuestas de un RIF anterior
    _lastLookedUp = '';
    if (_lookingUp || _lookupHint != null) {
      setState(() {
        _lookingUp = false;
        _lookupHint = null;
        _lookupFound = false;
        _lookupFailed = false;
        _nameLocked = false;
      });
    }
    _nameLocked = false;
    // Si el nombre lo puso la búsqueda anterior, se limpia para no dejar uno ajeno.
    if (_autoName != null && _clientNameCtrl.text.trim() == _autoName) {
      _clientNameCtrl.clear();
    }
    _autoName = null;
    if (_rifValid && widget.onLookupClient != null) {
      _lookupTimer = Timer(const Duration(milliseconds: 600), _lookupClient);
    }
  }

  String? get _rifError => AppInput.validate(
        AppInputKind.rif,
        _rifCtrl.text,
        required: _attempted,
      );
  String? get _clientNameError => AppInput.validate(
        AppInputKind.companyName,
        _clientNameCtrl.text,
        required: _attempted,
      );
  String? get _contactNameError => AppInput.validate(
        AppInputKind.personName,
        _contactNameCtrl.text,
        required: _attempted,
      );
  String? get _commentsError => AppInput.validate(
        AppInputKind.comments,
        _commentsCtrl.text,
      );
  String? get _contactTypeError =>
      _attempted ? AppInput.validateSelect(_contactType) : null;
  String? get _productError =>
      _attempted ? AppInput.validateSelect(_product) : null;

  bool get _formValid =>
      AppInput.validate(
            AppInputKind.rif,
            _rifCtrl.text,
            required: true,
          ) ==
          null &&
      AppInput.validate(
            AppInputKind.companyName,
            _clientNameCtrl.text,
            required: true,
          ) ==
          null &&
      AppInput.validate(
            AppInputKind.personName,
            _contactNameCtrl.text,
            required: true,
          ) ==
          null &&
      AppInput.validate(AppInputKind.comments, _commentsCtrl.text) == null &&
      AppInput.validateSelect(_contactType) == null &&
      AppInput.validateSelect(_product) == null;

  Future<void> _lookupClient() async {
    _lookupTimer?.cancel();
    final lookup = widget.onLookupClient;
    final id = _rifCtrl.text.trim().toUpperCase();
    final rifErr = AppInput.validate(AppInputKind.rif, id, required: true);
    if (lookup == null || rifErr != null) {
      setState(() => _attempted = true);
      return;
    }
    if (id == _lastLookedUp) return; // ya consultado
    _lastLookedUp = id;
    final seq = ++_lookupSeq;
    setState(() {
      _lookingUp = true;
      _lookupHint = null;
      _lookupFound = false;
      _lookupFailed = false;
    });
    AddProspectClientHint? hint;
    try {
      hint = await lookup(id);
    } catch (_) {
      // La consulta lanzó: se trata como fallo de validación, no se queda
      // en "Validando cliente…" para siempre.
      hint = AddProspectClientHint(clientId: id, clientName: '', failed: true);
    }
    if (!mounted || seq != _lookupSeq) return;
    setState(() {
      _lookingUp = false;
      if (hint != null && hint.failed) {
        // No se pudo validar: se permite seguir y reintentar al salir del campo.
        _lookupFailed = true;
        _lastLookedUp = '';
        _lookupHint =
            'No se pudo validar el cliente. Puedes continuar y escribir el nombre.';
      } else if (hint == null || !hint.exists) {
        _lookupHint = 'Cliente nuevo: no está en cartera.';
      } else {
        _lookupFound = true;
        final name = hint.clientName.trim();
        _lookupHint = name.isEmpty
            ? 'Cliente encontrado en cartera.'
            : 'Cliente encontrado en cartera: $name';
        if (name.isNotEmpty) {
          // El nombre oficial manda: se completa y se bloquea.
          _clientNameCtrl.text = name;
          _autoName = name;
          _nameLocked = true;
        }
      }
    });
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() => _attempted = true);
    if (!_formValid) return;
    setState(() => _loading = true);
    final draft = AddProspectDraft(
      clientId: _rifCtrl.text.trim().toUpperCase(),
      clientName: _clientNameCtrl.text.trim(),
      contactType: _contactType!,
      product: _product!,
      contactName: _contactNameCtrl.text.trim(),
      comments: _commentsCtrl.text.trim(),
    );
    try {
      final dynamic r = widget.onSubmit?.call(draft);
      if (r is Future) await r;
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
                constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Añadir prospecto',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  'Añade los datos del nuevo cliente.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          AppCloseButton(
                            onPressed: _loading ? null : widget.onClose,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Expanded(
                        child: ModalScrollView(
                          children: [
                            Focus(
                              // Al salir del campo también se busca (sin esperar el timer).
                              onFocusChange: (focused) {
                                if (!focused && _rifValid) _lookupClient();
                              },
                              child: AppTextField(
                                label: 'Cédula-RIF',
                                hint: 'V12345678',
                                kind: AppInputKind.rif,
                                controller: _rifCtrl,
                                enabled: !_loading,
                                errorText: _rifError,
                                onEditingComplete: _lookupClient,
                                onSubmitted: (_) => _lookupClient(),
                              ),
                            ),
                            if (_lookingUp || _lookupHint != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _lookingUp
                                    ? 'Validando cliente…'
                                    : _lookupHint!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: _lookupFound
                                          ? AppColors.primaryDeep
                                          : _lookupFailed
                                              ? AppColors.warning
                                              : AppColors.textSecondary,
                                    ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              label: 'Nombre del Cliente',
                              hint: 'Empresa o persona',
                              kind: AppInputKind.companyName,
                              controller: _clientNameCtrl,
                              enabled: !_loading,
                              readOnly: _nameLocked,
                              suffix: _nameLocked
                                  ? const Icon(Icons.lock_outline, size: 18)
                                  : null,
                              errorText: _clientNameError,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppSelectField<String>(
                              label: 'Tipo Contacto',
                              value: _contactType,
                              enabled: !_loading,
                              errorText: _contactTypeError,
                              items: [
                                for (final t in widget.contactTypeOptions)
                                  DropdownMenuItem(value: t, child: Text(t)),
                              ],
                              onChanged: _loading
                                  ? null
                                  : (v) => setState(() => _contactType = v),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppSelectField<String>(
                              label: 'Producto a Ofrecer',
                              value: _product,
                              enabled: !_loading,
                              errorText: _productError,
                              items: [
                                for (final p in widget.productOptions)
                                  DropdownMenuItem(value: p, child: Text(p)),
                              ],
                              onChanged: _loading
                                  ? null
                                  : (v) => setState(() => _product = v),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              label: 'Nombre de Contacto',
                              hint: 'Contacto en la empresa',
                              kind: AppInputKind.personName,
                              controller: _contactNameCtrl,
                              enabled: !_loading,
                              errorText: _contactNameError,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              label: 'Comentario',
                              hint: 'Notas adicionales',
                              kind: AppInputKind.comments,
                              controller: _commentsCtrl,
                              enabled: !_loading,
                              errorText: _commentsError,
                              maxLines: 4,
                              minLines: 3,
                            ),
                          ],
                        ),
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
                            label: 'Añadir Prospecto',
                            icon: Icons.person_add_alt_1,
                            loading: _loading,
                            onPressed: _loading ? null : _submit,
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
}
