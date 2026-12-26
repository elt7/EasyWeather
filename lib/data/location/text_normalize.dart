const _accentMap = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

String normalizeSearchText(String input) {
  final lower = input.trim().toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_accentMap[char] ?? char);
  }
  return buffer
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class ParsedCityQuery {
  const ParsedCityQuery({
    required this.raw,
    required this.city,
    this.uf,
  });

  final String raw;
  final String city;
  final String? uf;
}

ParsedCityQuery parseCityQuery(String input) {
  final raw = input.trim();
  final comma = RegExp(r'^(.*?)[,\-/]\s*([A-Za-z]{2})$');
  final match = comma.firstMatch(raw);
  if (match != null) {
    return ParsedCityQuery(
      raw: raw,
      city: match.group(1)!.trim(),
      uf: match.group(2)!.toUpperCase(),
    );
  }

  final parts = raw.split(RegExp(r'\s+'));
  if (parts.length >= 2 && parts.last.length == 2) {
    final maybeUf = parts.last.toUpperCase();
    if (RegExp(r'^[A-Z]{2}$').hasMatch(maybeUf)) {
      return ParsedCityQuery(
        raw: raw,
        city: parts.sublist(0, parts.length - 1).join(' '),
        uf: maybeUf,
      );
    }
  }

  return ParsedCityQuery(raw: raw, city: raw);
}
