import 'client_bank_product.dart';
import 'status_rules.dart';

/// Estatus de gestión. Viene siempre de la base de datos
/// (`GET /dim-status` o `descripStatus` de la gestión): ni ids ni labels
/// están fijos en el código.
class OpportunityStatus {
  const OpportunityStatus({required this.id, required this.label});

  /// `idStatus` de `dim-status`.
  final int id;

  /// `descripStatus` de `dim-status`.
  final String label;

  /// Etapa de negocio (configuración local, ver [StatusRules]).
  StatusStage? get stage => StatusRules.stageOf(id);

  /// Negocios activos: todo menos el logrado (el «no logrado» sigue aquí).
  bool get isActive => !isWon;

  bool get isWon => stage == StatusStage.logrado;

  bool get isLost => stage == StatusStage.perdido;

  @override
  bool operator ==(Object other) =>
      other is OpportunityStatus && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'OpportunityStatus($id, $label)';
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
    this.statusEspLabel = '',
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

  /// `descripStatusEsp` del estatus específico (vacío si la gestión no tiene).
  final String statusEspLabel;

  /// `idTipoContacto` crudo de la gestión (gestiones a veces no manda label).
  final int? idTipoContacto;

  String get clientLabel => '$clientName $clientId';
}

/// Opción de `dim-status-especificos` para selects (ui ⊀ crm_api).
/// Fila de `dim-status-accion-comercial`: combinación válida para una acción.
class StatusTerna {
  const StatusTerna({
    required this.idAccionComerc,
    required this.idStatus,
    required this.idStatusEsp,
  });

  final int idAccionComerc;
  final int idStatus;
  final int idStatusEsp;
}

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
    bool clearIdStatusEsp = false,
    String? statusEspLabel,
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
      idStatusEsp: clearIdStatusEsp ? null : (idStatusEsp ?? this.idStatusEsp),
      statusEspLabel: clearIdStatusEsp
          ? ''
          : (statusEspLabel ?? this.statusEspLabel),
      idTipoContacto: idTipoContacto ?? this.idTipoContacto,
    );
  }
}
