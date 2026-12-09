import 'client_bank_product.dart';

/// Estados de gestión. `negociacion` / `noLogrado` son legacy (no se ofrecen
/// en selects). UI activa: Por Contactar, En Proceso, Negocio Logrado.
enum OpportunityStatus {
  /// idStatus 2 — En Proceso
  enAnalisis,
  /// @Deprecated Figma-only; mismo idStatus 2 que [enAnalisis].
  negociacion,
  /// idStatus 1 — Por Contactar
  prospecto,
  /// @Deprecated idStatus 4 Completado — fuera de producto; solo decode legado.
  noLogrado,
  /// idStatus 3 — Negocio Logrado
  logrado,
}

extension OpportunityStatusLabel on OpportunityStatus {
  /// Labels = `descripStatus` de la API.
  String get label => switch (this) {
        OpportunityStatus.enAnalisis => 'En Proceso',
        OpportunityStatus.negociacion => 'En Proceso',
        OpportunityStatus.prospecto => 'Por Contactar',
        OpportunityStatus.noLogrado => 'Completado',
        OpportunityStatus.logrado => 'Negocio Logrado',
      };

  /// `idStatus` de producto (1–3; 4 legado Completado).
  int get apiId => switch (this) {
        OpportunityStatus.prospecto => 1,
        OpportunityStatus.enAnalisis => 2,
        OpportunityStatus.negociacion => 2,
        OpportunityStatus.logrado => 3,
        OpportunityStatus.noLogrado => 4,
      };

  /// Estados seleccionables en UI (sin Completado ni Negociación Figma).
  static const apiStatuses = <OpportunityStatus>[
    OpportunityStatus.prospecto,
    OpportunityStatus.enAnalisis,
    OpportunityStatus.logrado,
  ];

  /// Negocios activos: Por Contactar + En Proceso.
  bool get isActive =>
      this == OpportunityStatus.prospecto ||
      this == OpportunityStatus.enAnalisis ||
      this == OpportunityStatus.negociacion;

  /// Negocios logrados.
  bool get isWon => this == OpportunityStatus.logrado;
}

/// One row = one **acción comercial** for a client (same clientId may repeat).
/// [product] = acción comercial (crédito, C2P…). Cuentas van en [bankProducts].
class Opportunity {
  const Opportunity({
    required this.campaignDate,
    required this.clientName,
    required this.clientId,
    required this.product,
    required this.status,
    required this.sector,
    required this.economicGroup,
    required this.lastManagementDate,
    this.amountAchieved = '',
    this.comments = '',
    this.companyContact = '',
    this.contactType = '',
    this.contactCategory = '',
    this.categoryDetail = '',
    this.relationshipType = '',
    this.bankProducts = const [],
    this.expandable = false,
    this.idReg,
    this.idAccionComerc,
    this.idStatus,
    this.idStatusEsp,
    this.idTipoContacto,
  });

  final String campaignDate;
  final String clientName;
  final String clientId;
  /// Acción comercial (no cuenta bancaria).
  final String product;
  final OpportunityStatus status;
  final String sector;
  final String economicGroup;
  final String lastManagementDate;
  final String amountAchieved;
  final String comments;
  final String companyContact;
  /// Tipo de contacto de la gestión (`dim-tipos-contacto` / `tipoContacto`).
  final String contactType;
  /// Categoría del contacto (satélite `cliente-contactos.categContacto`).
  final String contactCategory;
  final String categoryDetail;
  /// Tipo de relación (satélite `cliente-contactos.tipoRel`).
  final String relationshipType;
  /// Cuentas / productos bancarios del cliente.
  final List<ClientBankProduct> bankProducts;
  final bool expandable;
  /// ID gestión API (`formularios-accion-comercial/{idReg}`). Null en mock.
  final int? idReg;
  /// Dim acción comercial (para terna PATCH status/statusEsp).
  final int? idAccionComerc;
  /// `idStatus` crudo de la API (para no inventar `idStatusEsp` al editar).
  final int? idStatus;
  /// Específico de status (`dim-status-especificos` / terna PATCH).
  final int? idStatusEsp;
  /// `idTipoContacto` crudo de la gestión (gestiones a veces no manda label).
  final int? idTipoContacto;

  String get clientLabel => '$clientName $clientId';
}

/// Opción de `dim-status-especificos` para selects (ui ⊀ crm_api).
class StatusEspChoice {
  const StatusEspChoice({
    required this.id,
    required this.label,
    required this.idStatus,
  });

  final int id;
  final String label;
  /// Padre en `dim-status` (filtro por estatus seleccionado).
  final int idStatus;
}

extension OpportunityCopy on Opportunity {
  Opportunity copyWith({
    String? campaignDate,
    String? clientName,
    String? clientId,
    String? product,
    OpportunityStatus? status,
    String? sector,
    String? economicGroup,
    String? lastManagementDate,
    String? amountAchieved,
    String? comments,
    String? companyContact,
    String? contactType,
    String? contactCategory,
    String? categoryDetail,
    String? relationshipType,
    List<ClientBankProduct>? bankProducts,
    bool? expandable,
    int? idReg,
    int? idAccionComerc,
    int? idStatus,
    int? idStatusEsp,
    int? idTipoContacto,
  }) {
    return Opportunity(
      campaignDate: campaignDate ?? this.campaignDate,
      clientName: clientName ?? this.clientName,
      clientId: clientId ?? this.clientId,
      product: product ?? this.product,
      status: status ?? this.status,
      sector: sector ?? this.sector,
      economicGroup: economicGroup ?? this.economicGroup,
      lastManagementDate: lastManagementDate ?? this.lastManagementDate,
      amountAchieved: amountAchieved ?? this.amountAchieved,
      comments: comments ?? this.comments,
      companyContact: companyContact ?? this.companyContact,
      contactType: contactType ?? this.contactType,
      contactCategory: contactCategory ?? this.contactCategory,
      categoryDetail: categoryDetail ?? this.categoryDetail,
      relationshipType: relationshipType ?? this.relationshipType,
      bankProducts: bankProducts ?? this.bankProducts,
      expandable: expandable ?? this.expandable,
      idReg: idReg ?? this.idReg,
      idAccionComerc: idAccionComerc ?? this.idAccionComerc,
      idStatus: idStatus ?? this.idStatus,
      idStatusEsp: idStatusEsp ?? this.idStatusEsp,
      idTipoContacto: idTipoContacto ?? this.idTipoContacto,
    );
  }
}
