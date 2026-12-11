import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

class AppPrimaryButton extends StatefulWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  State<AppPrimaryButton> createState() => _AppPrimaryButtonState();
}

class _AppPrimaryButtonState extends State<AppPrimaryButton> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.loading;
    final scale = !_down || !enabled ? 1.0 : 0.98;
    final shadow = _hover && enabled ? 10.0 : 6.0;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.loading ? '${widget.label}, cargando' : widget.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() {
          _hover = false;
          _down = false;
        }),
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          onTapDown: enabled ? (_) => setState(() => _down = true) : null,
          onTapUp: enabled ? (_) => setState(() => _down = false) : null,
          onTapCancel: () => setState(() => _down = false),
          onTap: enabled ? widget.onPressed : null,
          child: AnimatedScale(
            scale: scale,
            duration: AppMotion.fast,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.enter,
              decoration: BoxDecoration(
                borderRadius: AppRadii.borderPill,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: enabled || widget.loading
                      ? [
                          _hover && enabled
                              ? AppColors.primaryBright
                              : AppColors.primary,
                          AppColors.primaryDeep,
                        ]
                      : [
                          AppColors.border,
                          AppColors.textMuted,
                        ],
                ),
                boxShadow: enabled || widget.loading
                    ? [
                        BoxShadow(
                          color: AppColors.primaryDeep.withValues(alpha: 0.28),
                          blurRadius: shadow,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.sm + 2,
              ),
              constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.loading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.surface,
                      ),
                    )
                  else if (widget.icon != null) ...[
                    Icon(
                      widget.icon,
                      size: 18,
                      color: AppColors.surface,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      widget.loading ? 'Procesando…' : widget.label,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.surface,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
