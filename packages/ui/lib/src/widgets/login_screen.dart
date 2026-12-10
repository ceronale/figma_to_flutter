import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_feedback.dart';
import '../utils/app_input.dart';
import 'app_alert.dart';
import 'app_primary_button.dart';
import 'app_text_field.dart';
import 'crm_brand_assets.dart';

/// Pantalla de inicio de sesión (solo presentación: no conoce la API).
///
/// Valida el formato del correo y entrega [onSubmit] con el valor ya
/// recortado y en minúsculas. El estado (cargando, error, bloqueo por
/// intentos) lo maneja quien la usa.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onSubmit,
    this.loading = false,
    this.errorTitle,
    this.errorMessage,
    this.onDismissError,
    this.lockedSeconds = 0,
    this.initialEmail = '',
    this.productName = 'Gestión de Negocios DESA',
    this.microsoft = false,
  });

  final ValueChanged<String> onSubmit;
  final bool loading;
  final String? errorTitle;
  final String? errorMessage;
  final VoidCallback? onDismissError;

  /// Segundos que faltan para poder reintentar (0 = sin bloqueo).
  final int lockedSeconds;
  final String initialEmail;
  final String productName;

  /// Inicio de sesión con Microsoft: sin campo de correo (la identidad la
  /// da Microsoft); [onSubmit] se llama con una cadena vacía.
  final bool microsoft;

  static const _wideBreakpoint = 900.0;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail);
  String? _fieldError;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _clearFieldError() {
    if (_fieldError != null) setState(() => _fieldError = null);
  }

  bool get _blocked => widget.loading || widget.lockedSeconds > 0;

  void _submit() {
    if (_blocked) return;
    if (widget.microsoft) {
      widget.onSubmit('');
      return;
    }
    final raw = _email.text;
    final error = AppInput.validate(AppInputKind.email, raw, required: true);
    setState(() => _fieldError = error);
    if (error != null) return;
    widget.onSubmit(raw.trim().toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= LoginScreen._wideBreakpoint;
          final form = _Form(
            state: this,
            compact: !wide,
          );
          if (wide) {
            return Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _BrandPanel(productName: widget.productName),
                ),
                Expanded(
                  flex: 4,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        (constraints.maxHeight * 0.3)
                            .clamp(AppSpacing.xl, 280.0),
                        AppSpacing.xl,
                        AppSpacing.xl,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: form,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _BrandPanel(productName: widget.productName, compact: true),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: form,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.state, required this.compact});

  final _LoginScreenState state;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final w = state.widget;
    final textTheme = Theme.of(context).textTheme;
    final locked = w.lockedSeconds > 0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child:
            Transform.translate(offset: Offset(0, (1 - t) * 14), child: child),
      ),
      child: FocusTraversalGroup(
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text('Iniciar sesión', style: textTheme.headlineSmall),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                w.microsoft
                    ? 'Usa tu cuenta corporativa de Microsoft.'
                    : 'Ingresa con tu correo corporativo de oficial.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              // La alerta entra con animación y el título no se mueve (el
              // formulario va anclado arriba), así no "salta" al fallar.
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: locked
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: AppAlert(
                          severity: AppFeedbackSeverity.warning,
                          title: 'Demasiados intentos',
                          message:
                              'Por seguridad, espera ${w.lockedSeconds} s antes de reintentar.',
                        ),
                      )
                    : w.errorMessage != null
                        ? Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.md),
                            child: AppAlert(
                              severity: AppFeedbackSeverity.error,
                              title: w.errorTitle,
                              message: w.errorMessage!,
                              onDismiss: w.onDismissError,
                            ),
                          )
                        : const SizedBox(width: double.infinity),
              ),
              if (!w.microsoft) ...[
              AppTextField(
                  label: 'Correo corporativo',
                  hint: 'nombre@empresa.com',
                  controller: state._email,
                  kind: AppInputKind.email,
                  prefixIcon: Icons.mail_outline,
                  autofocus: true,
                  enabled: !w.loading,
                  errorText: state._fieldError,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    // Evita pegar espacios/saltos de línea alrededor del correo.
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  onChanged: (_) {
                    state._clearFieldError();
                    if (w.errorMessage != null) w.onDismissError?.call();
                  },
                  onSubmitted: (_) => state._submit(),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              AppPrimaryButton(
                label: w.microsoft ? 'Iniciar sesión con Microsoft' : 'Continuar',
                icon: w.microsoft ? Icons.login : Icons.arrow_forward,
                loading: w.loading,
                onPressed: locked ? null : state._submit,
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Acceso solo para oficiales registrados. Tu sesión se '
                      'cierra al salir o al expirar.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.productName, this.compact = false});

  final String productName;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final logo = Semantics(
      label: 'Mercantil',
      excludeSemantics: true,
      child: Image.asset(
        CrmBrandAssets.logoMercantilFull,
        package: 'ui',
        height: compact ? 30 : 40,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDeep, AppColors.primary],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.lg : AppSpacing.xxl,
          vertical: compact ? AppSpacing.xl : AppSpacing.xxl,
        ),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  logo,
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    productName,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.surface,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  logo,
                  const Spacer(),
                  Text(
                    'Tu cartera,\nclara y al día.',
                    style: textTheme.displaySmall?.copyWith(
                      color: AppColors.surface,
                      fontWeight: FontWeight.w300,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    productName,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.surface.withValues(alpha: 0.8),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
      ),
    );
  }
}

/// Pantalla mínima mientras se restaura la sesión guardada.
class AuthSplash extends StatelessWidget {
  const AuthSplash({super.key, this.message = 'Verificando sesión…'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryDeep, AppColors.primary],
          ),
        ),
        child: Center(
          child: Semantics(
            liveRegion: true,
            label: message,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  CrmBrandAssets.logoMercantilFull,
                  package: 'ui',
                  height: 36,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppColors.surface,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.surface.withValues(alpha: 0.85),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
