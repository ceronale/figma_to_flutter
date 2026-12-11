import 'opportunity.dart';

/// Criterios de búsqueda de Negocios activos / logrados.
///
/// Todos son opcionales; un filtro vacío no restringe. La lógica de coincidencia
/// vive aquí (una sola vez) para que ambas pantallas filtren igual.
class OpportunityFilters {
  const OpportunityFilters({
    this.economicGroup,
    this.product,
    this.status,
    this.idStatusEsp,
  });

  /// Sentinel in the grupo filter for rows with blank / missing group.
  static const unassignedEconomicGroup = 'Sin grupo asignado';

  final String? economicGroup;
  final String? product;
  final OpportunityStatus? status;

  /// `dim-status-especificos.idStatusEsp`.
  final int? idStatusEsp;

  bool get isEmpty => activeCount == 0;

  int get activeCount => [
        economicGroup,
        product,
        status,
        idStatusEsp,
      ].where((e) => e != null).length;

  /// Esta fila cumple todos los criterios activos.
  bool matches(Opportunity o, {DateTime? now}) {
    if (!matchesEconomicGroup(economicGroup, o.economicGroup)) return false;
    if (product != null && o.product != product) return false;
    if (status != null && o.status != status) return false;
    if (idStatusEsp != null && o.idStatusEsp != idStatusEsp) return false;
    return true;
  }

  /// True when [value] should match the current grupo filter selection.
  static bool matchesEconomicGroup(String? filter, String value) {
    if (filter == null) return true;
    if (filter == unassignedEconomicGroup) {
      return isUnassignedEconomicGroup(value);
    }
    return value.trim() == filter.trim();
  }

  static bool isUnassignedEconomicGroup(String value) {
    final g = value.trim();
    return g.isEmpty ||
        g == unassignedEconomicGroup ||
        g.toLowerCase() == 'sin grupo';
  }

  OpportunityFilters copyWith({
    String? economicGroup,
    String? product,
    OpportunityStatus? status,
    int? idStatusEsp,
    bool clearGroup = false,
    bool clearProduct = false,
    bool clearStatus = false,
    bool clearStatusEsp = false,
  }) {
    return OpportunityFilters(
      economicGroup: clearGroup ? null : (economicGroup ?? this.economicGroup),
      product: clearProduct ? null : (product ?? this.product),
      status: clearStatus ? null : (status ?? this.status),
      idStatusEsp: clearStatusEsp ? null : (idStatusEsp ?? this.idStatusEsp),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OpportunityFilters &&
      other.economicGroup == economicGroup &&
      other.product == product &&
      other.status == status &&
      other.idStatusEsp == idStatusEsp;

  @override
  int get hashCode => Object.hash(economicGroup, product, status, idStatusEsp);
}

/// Opciones de cada filtro: **solo lo que existe en las filas cargadas**.
///
/// Un catálogo completo (`dim-*`) trae valores que el oficial nunca verá en su
/// tabla; ofrecerlos solo lleva a resultados vacíos.
class OpportunityFilterOptions {
  const OpportunityFilterOptions({
    this.groups = const [],
    this.products = const [],
    this.statuses = const [],
    this.statusEsp = const [],
  });

  /// Grupos con [OpportunityFilters.unassignedEconomicGroup] primero si hay
  /// filas sin grupo.
  final List<String> groups;
  final List<String> products;
  final List<OpportunityStatus> statuses;

  /// `idStatus` = estatus de las filas que lo usan (para filtrar por estatus).
  final List<StatusEspChoice> statusEsp;

  factory OpportunityFilterOptions.fromRows(Iterable<Opportunity> rows) {
    final groups = <String>{};
    var hasUnassigned = false;
    final products = <String>{};
    final statuses = <int, OpportunityStatus>{};
    final esp = <int, StatusEspChoice>{};

    for (final o in rows) {
      final g = o.economicGroup.trim();
      if (OpportunityFilters.isUnassignedEconomicGroup(g)) {
        hasUnassigned = true;
      } else {
        groups.add(g);
      }
      final product = o.product.trim();
      if (product.isNotEmpty) products.add(product);
      if (o.status.label.trim().isNotEmpty) {
        statuses.putIfAbsent(o.status.id, () => o.status);
      }
      final espId = o.idStatusEsp;
      if (espId != null && o.statusEspLabel.trim().isNotEmpty) {
        esp.putIfAbsent(
          espId,
          () => StatusEspChoice(
            id: espId,
            label: o.statusEspLabel.trim(),
            idStatus: o.status.id,
          ),
        );
      }
    }

    List<String> sorted(Set<String> s) =>
        s.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return OpportunityFilterOptions(
      groups: [
        if (hasUnassigned) OpportunityFilters.unassignedEconomicGroup,
        ...sorted(groups),
      ],
      products: sorted(products),
      statuses: statuses.values.toList()..sort((a, b) => a.id - b.id),
      statusEsp: esp.values.toList()..sort((a, b) => a.id - b.id),
    );
  }
}
