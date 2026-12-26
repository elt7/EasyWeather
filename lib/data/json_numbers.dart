/// Safe numeric parsing for JSON values that may arrive as [int], [double],
/// [num] or numeric [String]. Dart's `as double` throws when JSON encodes a
/// whole number such as `28` instead of `28.0`.
library;

double asDouble(dynamic value, {double fallback = 0}) {
  if (value == null) return fallback;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is num) return value.toDouble();
  if (value is String) {
    final parsed = double.tryParse(value.replaceAll(',', '.').trim());
    if (parsed != null) return parsed;
  }
  return fallback;
}

int asInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is double) return value.round();
  if (value is num) return value.round();
  if (value is String) {
    final parsed = num.tryParse(value.replaceAll(',', '.').trim());
    if (parsed != null) return parsed.round();
  }
  return fallback;
}

num asNum(dynamic value, {num fallback = 0}) {
  if (value == null) return fallback;
  if (value is num) return value;
  if (value is String) {
    final parsed = num.tryParse(value.replaceAll(',', '.').trim());
    if (parsed != null) return parsed;
  }
  return fallback;
}

double? asDoubleOrNull(dynamic value) {
  if (value == null) return null;
  if (value is String && value.trim().isEmpty) return null;
  if (value is String && value.trim() == '*') return null;
  final parsed = asDouble(value, fallback: double.nan);
  if (parsed.isNaN) return null;
  return parsed;
}

int? asIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is String && (value.trim().isEmpty || value.trim() == '*')) {
    return null;
  }
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) {
    return num.tryParse(value.replaceAll(',', '.').trim())?.round();
  }
  return null;
}
