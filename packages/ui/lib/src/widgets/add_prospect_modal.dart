import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  });

  final String clientId;
  final String clientName;
  final bool exists;
  final String? codGrupo;
}

class AddProspectModal extends StatefulWidget {
  const AddProspectModal({
    super.key,
    this.onClose,
    this.onSubmit,
    this.onLookupClient,
    this.submitError,
    this.productOptions = const [
      'Crédito hipotecario',
      'Crédito personal',
      'Crédito de Vehículo',
      'C2P',
      'Afiliaciones de Servicio',
      'Crédito comercial',
    ],
    this.contactTypeOptions = const [
      'Visita presencial',
      'Llamada',
      'Videollamada',
      'Correo',
    ],
  });

  final VoidCallback? onClose;
  final ValueChanged<AddProspectDraft>? onSubmit;
  final Future<AddProspectClientHint?> Function(String clientId)? onLookupClient;
  final String? submitError;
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

  @override
  void initState() {
    super.initState();
    _rifCtrl.addListener(_onFieldChanged);
    _clientNameCtrl.addListener(_onFieldChanged);
    _contactNameCtrl.addListener(_onFieldChanged);
    _commentsCtrl.addListener(_onFieldChanged);
  }

  @override
  void dispose() {
    _rifCtrl
      ..removeListener(_onFieldChanged)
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

  bool get _canSubmit =>
      _rifCtrl.text.trim().isNotEmpty &&
      _clientNameCtrl.text.trim().isNotEmpty &&
      _contactType != null &&
      _product != null &&
      _contactNameCtrl.text.trim().isNotEmpty;

  Future<void> _lookupClient() async {
    final lookup = widget.onLookupClient;
    final id = _rifCtrl.text.trim();
    if (lookup == null || id.isEmpty) return;
    setState(() {
      _lookingUp = true;
      _lookupHint = null;
    });
    final hint = await lookup(id);
    if (!mounted) return;
    setState(() {
      _lookingUp = false;
      if (hint == null || !hint.exists) {
        _lookupHint = 'Cliente nuevo: no está en cartera.';
      } else {
        _lookupHint = 'Cliente encontrado en cartera.';
        if (hint.clientName.trim().isNotEmpty &&
            _clientNameCtrl.text.trim().isEmpty) {
          _clientNameCtrl.text = hint.clientName.trim();
        }
      }
    });
  }

  Future<void> _submit() async {
    if (!_canSubmit || _loading) return;
    setState(() => _loading = true);
    final draft = AddProspectDraft(
      clientId: _rifCtrl.text.trim(),
      clientName: _clientNameCtrl.text.trim(),
      contactType: _contactType!,
      product: _product!,
      contactName: _contactNameCtrl.text.trim(),
      comments: _commentsCtrl.text.trim(),
    );
    widget.onSubmit?.call(draft);
    if (mounted) setState(() => _loading = false);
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
                            AppTextField(
                              label: 'Cédula-RIF',
                              hint: 'V1234567 (Sin caracteres especiales)',
                              controller: _rifCtrl,
                              enabled: !_loading && !_lookingUp,
                              onEditingComplete: _lookupClient,
                              onSubmitted: (_) => _lookupClient(),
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
                                      color: AppColors.textSecondary,
                                    ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              label: 'Nombre del Cliente',
                              hint: 'Empresa o persona',
                              controller: _clientNameCtrl,
                              enabled: !_loading,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppSelectField<String>(
                              label: 'Tipo Contacto',
                              value: _contactType,
                              enabled: !_loading,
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
                              controller: _contactNameCtrl,
                              enabled: !_loading,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              label: 'Comentario',
                              hint: 'Notas adicionales',
                              controller: _commentsCtrl,
                              enabled: !_loading,
                              maxLines: 4,
                              minLines: 3,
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
                          ],
                        ),
                      ),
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
                            onPressed:
                                _loading || !_canSubmit ? null : _submit,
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
