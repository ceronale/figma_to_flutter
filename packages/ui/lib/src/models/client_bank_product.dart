/// Producto bancario del cliente (cuenta), no acción comercial.
class ClientBankProduct {
  const ClientBankProduct({
    required this.name,
    required this.accountNumber,
    this.currency = '',
    this.balance = '',
    this.saldoBs = '',
    this.saldoUsd = '',
    this.updatedAt = '',
    this.status = 'Activa',
  });

  /// Ej. Cuenta de ahorro, Cuenta corriente, Cuenta MN, Cuenta ME.
  final String name;
  final String accountNumber;

  /// Legacy single-currency hint (VES / USD). Prefer [saldoBs]/[saldoUsd].
  final String currency;
  final String balance;

  /// Saldo en bolívares (texto API).
  final String saldoBs;

  /// Saldo en dólares (texto API).
  final String saldoUsd;

  /// Fecha de actualización (`fchUltActualiz`), ya formateada para UI.
  final String updatedAt;

  final String status;
}
