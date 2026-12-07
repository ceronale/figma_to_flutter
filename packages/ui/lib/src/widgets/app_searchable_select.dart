import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../utils/search_normalize.dart';
import 'app_text_field.dart';

class AppSearchableOption<T> {
  const AppSearchableOption({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

/// Select con buscador — para listas largas (clientes, etc.).
class AppSearchableSelect<T> extends StatefulWidget {
  const AppSearchableSelect({
    super.key,
    required this.label,
    required this.options,
    this.value,
    this.onChanged,
    this.hint = 'Selecciona...',
    this.searchHint = 'Nombre, apellido o cédula/RIF',
    this.enabled = true,
    this.errorText,
  });

  final String label;
  final List<AppSearchableOption<T>> options;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String hint;
  final String searchHint;
  final bool enabled;
  final String? errorText;

  @override
  State<AppSearchableSelect<T>> createState() => _AppSearchableSelectState<T>();
}

class _AppSearchableSelectState<T> extends State<AppSearchableSelect<T>> {
  final _layerLink = LayerLink();
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();
  OverlayEntry? _overlay;
  bool _open = false;

  AppSearchableOption<T>? get _selected {
    if (widget.value == null) return null;
    for (final o in widget.options) {
      if (o.value == widget.value) return o;
    }
    return null;
  }

  @override
  void dispose() {
    _removeOverlay();
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
    if (_open) {
      _open = false;
      _searchCtrl.clear();
    }
  }

  void _toggle() {
    if (!widget.enabled || widget.onChanged == null) return;
    if (_open) {
      setState(() {
        _removeOverlay();
      });
      return;
    }
    _showOverlay();
  }

  void _showOverlay() {
    _removeOverlay();
    final box = context.findRenderObject() as RenderBox?;
    final width = box?.size.width ?? 320;

    _overlay = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => setState(_removeOverlay),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: Offset(0, (box?.size.height ?? 48) + 4),
              child: Material(
                elevation: 8,
                color: AppColors.surface,
                borderRadius: AppRadii.borderSm,
                child: SizedBox(
                  width: width,
                  child: _DropdownPanel<T>(
                    searchCtrl: _searchCtrl,
                    focusNode: _focusNode,
                    searchHint: widget.searchHint,
                    options: widget.options,
                    selected: widget.value,
                    onPick: (v) {
                      widget.onChanged?.call(v);
                      setState(_removeOverlay);
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_overlay!);
    setState(() => _open = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final selected = _selected;
    final muted = textTheme.bodyMedium?.copyWith(color: AppColors.textMuted);

    return CompositedTransformTarget(
      link: _layerLink,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: widget.label,
          labelStyle: textTheme.bodySmall,
          errorText: widget.errorText,
          isDense: true,
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: AppTextField.fieldPadding,
          border: OutlineInputBorder(borderRadius: AppRadii.borderSm),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppRadii.borderSm,
            borderSide: BorderSide(
              color: _open ? AppColors.primary : AppColors.border,
              width: _open ? 1.4 : 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: AppRadii.borderSm,
            borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: AppRadii.borderSm,
            borderSide: const BorderSide(color: AppColors.accent),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: AppRadii.borderSm,
            borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
          ),
          errorMaxLines: 2,
        ),
        child: InkWell(
          onTap: widget.enabled && widget.onChanged != null ? _toggle : null,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selected?.label ?? widget.hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: selected == null ? muted : textTheme.bodyMedium,
                ),
              ),
              Container(
                margin: const EdgeInsets.only(left: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.primaryDeep,
                  borderRadius: AppRadii.borderSm,
                ),
                child: Icon(
                  _open ? Icons.expand_less : Icons.expand_more,
                  size: 16,
                  color: AppColors.surface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DropdownPanel<T> extends StatefulWidget {
  const _DropdownPanel({
    required this.searchCtrl,
    required this.focusNode,
    required this.searchHint,
    required this.options,
    required this.selected,
    required this.onPick,
  });

  final TextEditingController searchCtrl;
  final FocusNode focusNode;
  final String searchHint;
  final List<AppSearchableOption<T>> options;
  final T? selected;
  final ValueChanged<T> onPick;

  @override
  State<_DropdownPanel<T>> createState() => _DropdownPanelState<T>();
}

class _DropdownPanelState<T> extends State<_DropdownPanel<T>> {
  @override
  void initState() {
    super.initState();
    widget.searchCtrl.addListener(_onQuery);
  }

  @override
  void dispose() {
    widget.searchCtrl.removeListener(_onQuery);
    super.dispose();
  }

  void _onQuery() => setState(() {});

  List<AppSearchableOption<T>> get _filtered {
    final q = widget.searchCtrl.text;
    return widget.options.where((o) {
      return matchesClientSearch(
        q,
        name: o.label,
        id: o.subtitle ?? '',
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filtered = _filtered;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 320),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: TextField(
              controller: widget.searchCtrl,
              focusNode: widget.focusNode,
              style: textTheme.bodyMedium,
              decoration: InputDecoration(
                hintText: widget.searchHint,
                hintStyle:
                    textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
                isDense: true,
                prefixIcon: const Icon(Icons.search, size: 18),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                border: OutlineInputBorder(borderRadius: AppRadii.borderSm),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppRadii.borderSm,
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppRadii.borderSm,
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.4),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      'Sin resultados',
                      style: textTheme.bodySmall,
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final o = filtered[i];
                      final selected = o.value == widget.selected;
                      return ListTile(
                        dense: true,
                        selected: selected,
                        selectedTileColor:
                            AppColors.primary.withValues(alpha: 0.08),
                        title: Text(o.label, style: textTheme.bodyMedium),
                        subtitle: o.subtitle == null || o.subtitle!.isEmpty
                            ? null
                            : Text(o.subtitle!, style: textTheme.bodySmall),
                        onTap: () => widget.onPick(o.value),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
