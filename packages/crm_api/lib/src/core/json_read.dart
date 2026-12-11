/// Lectores tolerantes para JSON de la API.
///
/// Un campo con otro tipo (p. ej. número donde se esperaba texto) no debe
/// tumbar toda una lista: se convierte si es razonable o se devuelve `null`.
library;

String? jsonStr(Object? v) => switch (v) {
      null => null,
      String s => s,
      num n => n.toString(),
      bool b => b.toString(),
      _ => null,
    };

int? jsonInt(Object? v) => switch (v) {
      null => null,
      int i => i,
      num n => n.isFinite ? n.toInt() : null,
      String s => int.tryParse(s.trim()) ?? num.tryParse(s.trim())?.toInt(),
      _ => null,
    };

bool? jsonBool(Object? v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.trim().toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
  }
  return null;
}
