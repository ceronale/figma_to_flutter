/// Lowercase + quita acentos/diacríticos (ó→o, ñ→n).
String foldSearch(String value) {
  const from = 'áàäâãåéèëêíìïîóòöôõúùüûñçÁÀÄÂÃÅÉÈËÊÍÌÏÎÓÒÖÔÕÚÙÜÛÑÇ';
  const to = 'aaaaaaeeeeiiiiooooouuuuncAAAAAAEEEEIIIIOOOOOUUUUNC';
  final buf = StringBuffer();
  for (final ch in value.split('')) {
    final i = from.indexOf(ch);
    buf.write(i >= 0 ? to[i] : ch);
  }
  // Acentos combinados (NFD: "o" + U+0301) y caracteres de control fuera.
  return buf
      .toString()
      .replaceAll(RegExp(r'[\u0300-\u036f\u0000-\u001f\u007f]'), '')
      .toLowerCase();
}

String normalizeClientId(String value) =>
    foldSearch(value).replaceAll(RegExp(r'[\s.\-]'), '');

bool matchesClientSearch(String query,
    {required String name, required String id}) {
  final q = query.trim();
  if (q.isEmpty) return true;
  final folded = foldSearch(q);
  final idQ = normalizeClientId(q);
  final nameFolded = foldSearch(name);
  if (nameFolded.contains(folded)) return true;
  // Una búsqueda solo de signos ("-", ".") no tiene id: no debe coincidir con todo.
  if (idQ.isNotEmpty && normalizeClientId(id).contains(idQ)) return true;
  final nameParts = nameFolded.split(RegExp(r'\s+'));
  final queryParts = folded.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  return queryParts.every((p) => nameParts.any((n) => n.contains(p)));
}
