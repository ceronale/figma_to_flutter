/// Lowercase + quita acentos/diacríticos (ó→o, ñ→n).
String foldSearch(String value) {
  const from = 'áàäâãåéèëêíìïîóòöôõúùüûñçÁÀÄÂÃÅÉÈËÊÍÌÏÎÓÒÖÔÕÚÙÜÛÑÇ';
  const to = 'aaaaaaeeeeiiiiooooouuuuncAAAAAAEEEEIIIIOOOOOUUUUNC';
  final buf = StringBuffer();
  for (final ch in value.split('')) {
    final i = from.indexOf(ch);
    buf.write(i >= 0 ? to[i] : ch);
  }
  return buf.toString().toLowerCase();
}

String normalizeClientId(String value) =>
    foldSearch(value).replaceAll(RegExp(r'[\s.\-]'), '');

bool matchesClientSearch(String query, {required String name, required String id}) {
  final q = query.trim();
  if (q.isEmpty) return true;
  final folded = foldSearch(q);
  final idQ = normalizeClientId(q);
  final nameFolded = foldSearch(name);
  if (nameFolded.contains(folded)) return true;
  if (normalizeClientId(id).contains(idQ)) return true;
  final nameParts = nameFolded.split(RegExp(r'\s+'));
  final queryParts = folded.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  return queryParts.every((p) => nameParts.any((n) => n.contains(p)));
}
