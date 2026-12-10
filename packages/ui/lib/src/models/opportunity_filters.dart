import '../utils/app_table_sort.dart';
import 'opportunity.dart';

/// Ventana de "Última gestión" para filtrar por antigüedad.
enum LastManagementPeriod {
  days7(7, 'Últimos 7 días'),
  days30(30, 'Últimos 30 días'),
  days90(90, 'Últimos 90 días');

  const LastManagementPeriod(this.days, this.label);

  final int days;
  final String label;
}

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
    this.sector,
    this.contactType,
    this.lastManagement,
  });

  /// Sentinel in the grupo filter for rows with blank / missing group.
  static const unassignedEconomicGroup = 'Sin grupo asignado';

  final String? economicGroup;
  final String? product;
  final OpportunityStatus? status;

  /// `dim-status-especificos.idStatusEsp`.
  final int? idStatusEsp;
  final String? sector;
  final String? contactType;
  final LastManagementPeriod? lastManagement;

  bool get isEmpty => activeCount == 0;

  int get activeCount => [
        economicGroup,
        product,
        status,
        idStatusEsp,
        sector,
        contactType,
        lastManagement,
      ].where((e) => e != null).length;

  /// Esta fila cumple todos los criterios activos.
  bool matches(Opportunity o, {DateTime? now}) {
    if (!matchesEconomicGroup(economicGroup, o.economicGroup)) return false;
    if (product != null && o.product != product) return false;
    if (status != null && o.status != status) return false;
    if (idStatusEsp != null && o.idStatusEsp != idStatusEsp) return false;
    if (sector != null && o.sector.trim() != sector) return false;
    if (contactType != null && o.contactType.trim() != contactType) {
      return false;
    }
    final period = lastManagement;
    if (period != null) {
      final date = parseDateLabel(o.lastManagementDate);
      if (date == null) return false;
      final today = now ?? DateTime.now();
      final limit = DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: period.days));
      if (date.isBefore(limit)) return false;
    }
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
    String? sector,
    String? contactType,
    LastManagementPeriod? lastManagement,
    bool clearGroup = false,
    bool clearProduct = false,
    bool clearStatus = false,
    bool clearStatusEsp = false,
    bool clearSector = false,
    bool clearContactType = false,
    bool clearLastManagement = false,
  }) {
    return OpportunityFilters(
      economicGroup: clearGroup ? null : (economicGroup ?? this.economicGroup),
      product: clearProduct ? null : (product ?? this.product),
      status: clearStatus ? null : (status ?? this.status),
      idStatusEsp: clearStatusEsp ? null : (idStatusEsp ?? this.idStatusEsp),
      sector: clearSector ? null : (sector ?? this.sector),
      contactType:
          clearContactType ? null : (contactType ?? this.contactType),
      lastManagement: clearLastManagement
          ? null
          : (lastManagement ?? this.lastManagement),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OpportunityFilters &&
      other.economicGroup == economicGroup &&
      other.product == product &&
      other.status == status &&
      other.idStatusEsp == idStatusEsp &&
      other.sector == sector &&
      other.contactType == contactType &&
      other.lastManagement == lastManagement;

  @override
  int get hashCode => Object.hash(
        economicGroup,
        product,
        status,
        idStatusEsp,
        sector,
        contactType,
        lastManagement,
      );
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
    this.sectors = const [],
    this.contactTypes = const [],
  });

  /// Grupos con [OpportunityFilters.unassignedEconomicGroup] primero si hay
  /// filas sin grupo.
  final List<String> groups;
  final List<String> products;
  final List<OpportunityStatus> statuses;

  /// `idStatus` = estatus de las filas que lo usan (para filtrar por estatus).
  final List<StatusEspChoice> statusEsp;
  final List<String> sectors;
  final List<String> contactTypes;

  factory OpportunityFilterOptions.fromRows(Iterable<Opportunity> rows) {
    final groups = <String>{};
    var hasUnassigned = false;
    final products = <String>{};
    final statuses = <int, OpportunityStatus>{};
    final esp = <int, StatusEspChoice>{};
    final sectors = <String>{};
    final contactTypes = <String>{};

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
      final sector = o.sector.trim();
      if (sector.isNotEmpty) sectors.add(sector);
      final contact = o.contactType.trim();
      if (contact.isNotEmpty) contactTypes.add(contact);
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
      sectors: sorted(sectors),
      contactTypes: sorted(contactTypes),
    );
  }
}
