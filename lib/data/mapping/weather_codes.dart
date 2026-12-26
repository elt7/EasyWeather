/// Maps WMO, MET Norway and CPTEC condition codes onto the existing
/// OpenWeather-style icon set (`01d.png` … `50n.png`) and pt-BR labels.
library;

class WeatherAppearance {
  const WeatherAppearance({
    required this.icon,
    required this.condition,
    required this.description,
    required this.code,
  });

  final String icon;
  final String condition;
  final String description;
  final int code;
}

String iconForWmo(int code, {required bool isDay}) {
  final suffix = isDay ? 'd' : 'n';
  final prefix = switch (code) {
    0 => '01',
    1 => '02',
    2 => '03',
    3 => '04',
    45 || 48 => '50',
    51 || 53 || 55 || 56 || 57 => '09',
    61 || 63 || 65 || 66 || 67 => '10',
    71 || 73 || 75 || 77 || 85 || 86 => '13',
    80 || 81 || 82 => '09',
    95 || 96 || 99 => '11',
    _ => '03',
  };
  return '$prefix$suffix';
}

WeatherAppearance appearanceForWmo(int code, {required bool isDay}) {
  final description = switch (code) {
    0 => 'Céu limpo',
    1 => 'Predominantemente limpo',
    2 => 'Parcialmente nublado',
    3 => 'Nublado',
    45 => 'Névoa',
    48 => 'Névoa com geada',
    51 => 'Garoa fraca',
    53 => 'Garoa moderada',
    55 => 'Garoa intensa',
    56 => 'Garoa congelante fraca',
    57 => 'Garoa congelante intensa',
    61 => 'Chuva fraca',
    63 => 'Chuva moderada',
    65 => 'Chuva forte',
    66 => 'Chuva congelante fraca',
    67 => 'Chuva congelante forte',
    71 => 'Neve fraca',
    73 => 'Neve moderada',
    75 => 'Neve forte',
    77 => 'Grãos de neve',
    80 => 'Pancadas de chuva fracas',
    81 => 'Pancadas de chuva moderadas',
    82 => 'Pancadas de chuva violentas',
    85 => 'Pancadas de neve fracas',
    86 => 'Pancadas de neve fortes',
    95 => 'Trovoada',
    96 => 'Trovoada com granizo fraco',
    99 => 'Trovoada com granizo forte',
    _ => 'Condição variável',
  };

  final condition = switch (code) {
    0 || 1 => 'Céu limpo',
    2 => 'Parcialmente nublado',
    3 => 'Nublado',
    45 || 48 => 'Névoa',
    51 || 53 || 55 || 56 || 57 => 'Garoa',
    61 || 63 || 65 || 66 || 67 || 80 || 81 || 82 => 'Chuva',
    71 || 73 || 75 || 77 || 85 || 86 => 'Neve',
    95 || 96 || 99 => 'Trovoada',
    _ => 'Tempo variável',
  };

  return WeatherAppearance(
    icon: iconForWmo(code, isDay: isDay),
    condition: condition,
    description: description,
    code: code,
  );
}

int wmoFromMetSymbol(String symbol) {
  final code = symbol.toLowerCase().split('_').first;
  return switch (code) {
    'clearsky' => 0,
    'fair' => 1,
    'partlycloudy' => 2,
    'cloudy' => 3,
    'fog' => 45,
    'lightrain' || 'lightrainshowers' => 61,
    'rain' || 'rainshowers' => 63,
    'heavyrain' || 'heavyrainshowers' => 65,
    'lightrainandthunder' ||
    'rainandthunder' ||
    'heavyrainandthunder' ||
    'lightrainshowersandthunder' ||
    'rainshowersandthunder' ||
    'heavyrainshowersandthunder' =>
      95,
    'lightsleet' ||
    'sleet' ||
    'heavysleet' ||
    'lightsleetshowers' ||
    'sleetshowers' ||
    'heavysleetshowers' =>
      66,
    'lightsnow' ||
    'snow' ||
    'heavysnow' ||
    'lightsnowshowers' ||
    'snowshowers' ||
    'heavysnowshowers' =>
      71,
    _ => 3,
  };
}

bool isDayFromMetSymbol(String symbol, {bool fallback = true}) {
  final lower = symbol.toLowerCase();
  if (lower.endsWith('_night') || lower.endsWith('_polartwilight')) {
    return false;
  }
  if (lower.endsWith('_day')) return true;
  return fallback;
}

/// CPTEC/INPE weather abbreviations used in the XML forecast service.
WeatherAppearance appearanceForCptec(String tempo, {bool isDay = true}) {
  final code = tempo.trim().toLowerCase();
  final mapped = switch (code) {
    'ec' => (0, 'Encoberto com chuviscos isolados'),
    'ci' => (80, 'Chuvas isoladas'),
    'c' => (63, 'Chuva'),
    'in' => (3, 'Instável'),
    'pp' => (2, 'Possibilidade de pancadas de chuva'),
    'cm' => (61, 'Chuva pela manhã'),
    'cn' => (61, 'Chuva à noite'),
    'pt' => (95, 'Pancadas de chuva à tarde'),
    'pm' => (80, 'Pancadas de chuva pela manhã'),
    'np' => (80, 'Nublado com pancadas de chuva'),
    'pc' => (80, 'Pancadas de chuva'),
    'pn' => (2, 'Parcialmente nublado'),
    'cv' => (61, 'Chuvisco'),
    'ch' => (80, 'Chuvoso'),
    't' => (95, 'Tempestade'),
    'ps' => (0, 'Predomínio de sol'),
    'e' => (3, 'Encoberto'),
    'n' => (3, 'Nublado'),
    'cl' => (0, 'Céu claro'),
    'nv' => (45, 'Nevoeiro'),
    'g' => (48, 'Geada'),
    'ne' => (71, 'Neve'),
    'nd' => (3, 'Não definido'),
    'pnt' => (95, 'Pancadas de chuva à noite'),
    'psc' => (80, 'Possibilidade de chuva'),
    'pcm' => (80, 'Possibilidade de chuva pela manhã'),
    'pct' => (80, 'Possibilidade de chuva à tarde'),
    'pcn' => (80, 'Possibilidade de chuva à noite'),
    'npt' => (95, 'Nublado com pancadas à tarde'),
    'npn' => (80, 'Nublado com pancadas à noite'),
    'ncn' => (61, 'Nublado com possibilidade de chuva à noite'),
    'nct' => (61, 'Nublado com possibilidade de chuva à tarde'),
    'ncm' => (61, 'Nublado com possibilidade de chuva pela manhã'),
    'npm' => (80, 'Nublado com pancadas pela manhã'),
    'npp' => (2, 'Nublado com possibilidade de chuva'),
    'vn' => (3, 'Variação de nebulosidade'),
    'ct' => (61, 'Chuva à tarde'),
    'ppn' => (2, 'Possibilidade de pancadas à noite'),
    'ppt' => (2, 'Possibilidade de pancadas à tarde'),
    'ppm' => (2, 'Possibilidade de pancadas pela manhã'),
    _ => (3, 'Condição CPTEC ($code)'),
  };

  final appearance = appearanceForWmo(mapped.$1, isDay: isDay);
  return WeatherAppearance(
    icon: appearance.icon,
    condition: appearance.condition,
    description: mapped.$2,
    code: mapped.$1,
  );
}

int severityRankForWmo(int code) {
  if (code >= 95) return 6;
  if (code >= 80) return 5;
  if (code >= 61) return 4;
  if (code >= 51) return 3;
  if (code >= 45) return 2;
  if (code >= 2) return 1;
  return 0;
}

String _normalizeConditionText(String text) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const to = 'aaaaaeeeeiiiiooooouuuucn';
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    final index = from.indexOf(char);
    buffer.write(index >= 0 ? to[index] : char);
  }
  return buffer.toString();
}

bool _containsAny(String text, List<String> needles) {
  return needles.any(text.contains);
}

/// Maps official INMET/CPTEC Portuguese condition text onto the icon set so
/// the main illustration stays consistent with the displayed description.
WeatherAppearance appearanceForOfficialText(
  String text, {
  required bool isDay,
}) {
  final normalized = _normalizeConditionText(text);
  late final int code;

  if (_containsAny(normalized, [
    'trovoada',
    'trovoadas',
    'tempestade',
    'temporal',
    'raio',
    'raios',
  ])) {
    code = 95;
  } else if (_containsAny(normalized, ['neve', 'nevando'])) {
    code = 71;
  } else if (_containsAny(normalized, [
    'pancada',
    'pancadas',
    'chuva',
    'chuvas',
    'chuvisco',
    'chuviscos',
    'garoa',
    'chuvoso',
  ])) {
    code = normalized.contains('pancada') ? 80 : 63;
  } else if (_containsAny(normalized, [
    'nevoa',
    'nevoeiro',
    'neblina',
    'nevoa seca',
  ])) {
    code = 45;
  } else if (_containsAny(normalized, [
    'parcialmente nublado',
    'poucas nuvens',
    'nuvens dispersas',
    'variacao de nebulosidade',
  ])) {
    code = 2;
  } else if (_containsAny(normalized, [
    'muitas nuvens',
    'encoberto',
    'nublado',
    'ceu nublado',
  ])) {
    code = 3;
  } else if (_containsAny(normalized, [
    'ceu limpo',
    'ceu claro',
    'predominio de sol',
    'ensolarado',
    'claro',
    'limpo',
  ])) {
    code = 0;
  } else {
    code = 3;
  }

  final appearance = appearanceForWmo(code, isDay: isDay);
  return WeatherAppearance(
    icon: appearance.icon,
    condition: appearance.condition,
    description: text,
    code: code,
  );
}
