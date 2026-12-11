import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_feedback.dart';
import '../utils/app_input.dart';
import 'app_alert.dart';
import 'app_primary_button.dart';
import 'app_text_field.dart';
import 'crm_brand_assets.dart';
import 'crm_header.dart';

/// Pantalla de inicio de sesión (solo presentación: no conoce la API).
///
/// Foto de las torres a pantalla completa y un panel blanco de borde curvo
/// con la bienvenida. Con [microsoft] solo hay un botón (la identidad la da
/// Microsoft); si no, pide el correo, lo valida y entrega [onSubmit] ya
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
    this.productName = 'Sistemática comercial',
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

  /// Inicio de sesión con Microsoft: sin campo de correo; [onSubmit] se
  /// llama con una cadena vacía.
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
      body: Column(
        children: [
          const CrmHeader(showUser: false),
          Expanded(child: _content()),
        ],
      ),
    );
  }

  Widget _content() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= LoginScreen._wideBreakpoint;
        final form = _Form(state: this);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (wide)
              // Desplazada a la derecha para que las torres queden al lado
              // de la curva y no detrás del panel blanco.
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                left: constraints.maxWidth * 0.1,
                child: const _Backdrop(alignment: Alignment.centerLeft),
              )
            else
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: _narrowPhotoHeight(constraints.maxHeight),
                child: const _Backdrop(alignment: Alignment(0.2, -0.3)),
              ),
            if (wide)
              _widePanel(constraints, form)
            else
              _narrowPanel(constraints, form),
          ],
        );
      },
    );
  }

  static double _narrowPhotoHeight(double maxHeight) =>
      (maxHeight * 0.34).clamp(160.0, 300.0);

  /// Panel blanco con el borde derecho curvo; el contenido se centra en la
  /// parte siempre visible (hasta donde llega la curva abajo).
  Widget _widePanel(BoxConstraints c, Widget form) {
    final panelWidth = c.maxWidth * _CurvedPanelClipper.topFraction;
    final safeWidth = c.maxWidth * _CurvedPanelClipper.bottomFraction;
    return Align(
      alignment: Alignment.centerLeft,
      child: ClipPath(
        clipper: const _CurvedPanelClipper(),
        child: ColoredBox(
          color: AppColors.surface,
          child: SizedBox(
            width: panelWidth,
            height: c.maxHeight,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: safeWidth,
                height: c.maxHeight,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      (c.maxHeight * 0.3).clamp(AppSpacing.xl, 280.0),
                      AppSpacing.xl,
                      AppSpacing.xl,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: form,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Foto arriba y hoja blanca de esquinas redondeadas debajo.
  Widget _narrowPanel(BoxConstraints c, Widget form) {
    const radius = 28.0;
    final top = _narrowPhotoHeight(c.maxHeight) - radius;
    return Positioned(
      top: top,
      left: 0,
      right: 0,
      bottom: 0,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: form,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Foto de fondo (con degradado de marca si el asset no carga).
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Image.asset(
        CrmBrandAssets.loginBackground,
        package: 'ui',
        fit: BoxFit.cover,
        alignment: alignment,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryDeep, AppColors.primary],
            ),
          ),
        ),
      ),
    );
  }
}

/// Recorte del panel: arriba llega a [topFraction] del ancho de la pantalla,
/// abajo a [bottomFraction], con una curva suave que abraza la foto.
class _CurvedPanelClipper extends CustomClipper<Path> {
  const _CurvedPanelClipper();

  static const topFraction = 0.575;
  static const bottomFraction = 0.43;

  @override
  Path getClip(Size size) {
    // `size.width` es el ancho del panel (= topFraction del total).
    final bottomX = size.width * (bottomFraction / topFraction);
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..quadraticBezierTo(bottomX, size.height * 0.38, bottomX, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _Form extends StatelessWidget {
  const _Form({required this.state});

  final _LoginScreenState state;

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
              Text(
                'Bienvenido',
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.info,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                header: true,
                child: Text(
                  w.productName,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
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
              Center(
                child: SizedBox(
                  width: w.microsoft ? 168 : double.infinity,
                  child: AppPrimaryButton(
                    label: w.microsoft ? 'Inicia sesión' : 'Continuar',
                    loading: w.loading,
                    onPressed: locked ? null : state._submit,
                  ),
                ),
              ),
            ],
          ),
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
