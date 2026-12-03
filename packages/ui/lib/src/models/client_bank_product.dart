/// Producto bancario del cliente (cuenta), no acción comercial.
class ClientBankProduct {
  const ClientBankProduct({
    required this.name,
    required this.accountNumber,
    required this.currency,
    this.balance = '',
    this.status = 'Activa',
  });

  /// Ej. Cuenta de ahorro, Cuenta corriente, Cuenta MN, Cuenta ME.
  final String name;
  final String accountNumber;
  final String currency;
  final String balance;
  final String status;
}
