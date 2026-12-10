import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Dirección de orden en tablas CRM.
enum AppSortDirection { none, asc, desc }

/// Estado de sort por columna.
class AppSortState {
  const AppSortState({
    this.columnId,
    this.direction = AppSortDirection.none,
  });

  final String? columnId;
  final AppSortDirection direction;

  bool get isActive =>
      columnId != null && direction != AppSortDirection.none;

  AppSortState forColumn(String id) {
    if (columnId != id || direction == AppSortDirection.none) {
      return AppSortState(columnId: id, direction: AppSortDirection.asc);
    }
    if (direction == AppSortDirection.asc) {
      return AppSortState(columnId: id, direction: AppSortDirection.desc);
    }
    return const AppSortState();
  }

  AppSortState copyWith({
    String? columnId,
    AppSortDirection? direction,
    bool clear = false,
  }) {
    if (clear) return const AppSortState();
    return AppSortState(
      columnId: columnId ?? this.columnId,
      direction: direction ?? this.direction,
    );
  }
}

/// Sort estable: empates conservan el orden original (índice).
List<T> stableSorted<T>(
  List<T> source,
  int Function(T a, T b) compare, {
  bool descending = false,
}) {
  final indexed = [
    for (var i = 0; i < source.length; i++) (i, source[i]),
  ];
  indexed.sort((a, b) {
    final c = compare(a.$2, b.$2);
    if (c != 0) return descending ? -c : c;
    return a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

int compareText(String a, String b) =>
    a.toLowerCase().trim().compareTo(b.toLowerCase().trim());

/// Fechas `dd/MM/yyyy` o ISO sueltas; falla → 0.
int compareDateLabel(String a, String b) {
  final da = parseDateLabel(a);
  final db = parseDateLabel(b);
  if (da == null && db == null) return compareText(a, b);
  if (da == null) return 1;
  if (db == null) return -1;
  return da.compareTo(db);
}

int compareAmount(String a, String b) {
  final na = _parseAmount(a);
  final nb = _parseAmount(b);
  return na.compareTo(nb);
}

/// Fecha de una etiqueta `dd/MM/yyyy` (o ISO). `null` si no se puede leer.
DateTime? parseDateLabel(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(s);
  if (m != null) {
    return DateTime(
      int.parse(m[3]!),
      int.parse(m[2]!),
      int.parse(m[1]!),
    );
  }
  return DateTime.tryParse(s);
}

double _parseAmount(String raw) {
  final cleaned = raw.trim().replaceAll(RegExp(r'[^\d.,\-]'), '');
  if (cleaned.isEmpty) return 0;
  // 1.234,56 → 1234.56 ; 1234.56 → 1234.56
  if (cleaned.contains(',') && cleaned.contains('.')) {
    return double.tryParse(cleaned.replaceAll('.', '').replaceAll(',', '.')) ??
        0;
  }
  if (cleaned.contains(',')) {
    return double.tryParse(cleaned.replaceAll(',', '.')) ?? 0;
  }
  return double.tryParse(cleaned) ?? 0;
}

/// Header de columna ordenable (ícono clásico ↑↓).
class AppSortHeader extends StatelessWidget {
  const AppSortHeader({
    super.key,
    required this.label,
    required this.columnId,
    required this.sort,
    required this.onSort,
    this.style,
    this.textAlign = TextAlign.start,
    this.light = false,
  });

  final String label;
  final String columnId;
  final AppSortState sort;
  final ValueChanged<String> onSort;
  final TextStyle? style;
  final TextAlign textAlign;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final active = sort.columnId == columnId && sort.isActive;
    final iconColor = light
        ? AppColors.surface.withValues(alpha: active ? 1 : 0.7)
        : (active ? AppColors.primaryDeep : AppColors.textMuted);
    final icon = switch (active ? sort.direction : AppSortDirection.none) {
      AppSortDirection.asc => Icons.arrow_upward,
      AppSortDirection.desc => Icons.arrow_downward,
      AppSortDirection.none => Icons.unfold_more,
    };

    return Tooltip(
      message: active
          ? (sort.direction == AppSortDirection.asc
              ? 'Orden ascendente — clic para invertir'
              : 'Orden descendente — clic para quitar')
          : 'Ordenar por $label',
      child: InkWell(
        onTap: () => onSort(columnId),
        borderRadius: AppRadii.borderSm,
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              // Flexible (no Expanded): el ícono no se recorta en columnas estrechas
              // como Campaña.
              Flexible(
                child: Text(
                  label,
                  style: style?.copyWith(
                    color: active
                        ? (light ? AppColors.surface : AppColors.primaryDeep)
                        : style?.color,
                    fontWeight: active ? FontWeight.w700 : style?.fontWeight,
                  ),
                  textAlign: textAlign,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 2),
              Icon(icon, size: 16, color: iconColor),
            ],
          ),
        ),
      ),
    );
  }
}
