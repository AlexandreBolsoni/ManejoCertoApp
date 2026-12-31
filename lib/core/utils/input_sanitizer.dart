import 'dart:math' as math;

/// Validacao, normalizacao e sanitizacao defensiva portada de
/// `ManejoCerto/src/core/security/security.utils.ts` e utilitarios geograficos.
class InputSanitizer {
  const InputSanitizer._();

  static const Set<String> validBrazilUfs = {
    'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO',
    'MA', 'MT', 'MS', 'MG', 'PA', 'PB', 'PR', 'PE', 'PI',
    'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO',
  };

  static const Map<String, String> _brazilStateNameToUf = {
    'acre': 'AC',
    'alagoas': 'AL',
    'amapa': 'AP',
    'amazonas': 'AM',
    'bahia': 'BA',
    'ceara': 'CE',
    'distrito federal': 'DF',
    'espirito santo': 'ES',
    'goias': 'GO',
    'maranhao': 'MA',
    'mato grosso': 'MT',
    'mato grosso do sul': 'MS',
    'minas gerais': 'MG',
    'para': 'PA',
    'paraiba': 'PB',
    'parana': 'PR',
    'pernambuco': 'PE',
    'piaui': 'PI',
    'rio de janeiro': 'RJ',
    'rio grande do norte': 'RN',
    'rio grande do sul': 'RS',
    'rondonia': 'RO',
    'roraima': 'RR',
    'santa catarina': 'SC',
    'sao paulo': 'SP',
    'sergipe': 'SE',
    'tocantins': 'TO',
  };

  static final RegExp _suspiciousPattern = RegExp(
    r'<\s*/?\s*(script|iframe|object|embed|svg|math|style|link|meta|base|form)\b|on[a-z]+\s*=|javascript\s*:|vbscript\s*:|data\s*:\s*text/html|document\s*\.\s*(cookie|write)|eval\s*\(',
    caseSensitive: false,
  );

  static final RegExp _jpegDataUrlPattern =
      RegExp(r'^data:image/jpeg;base64,[A-Za-z0-9+/=]+$');

  static bool containsSuspiciousPattern(String raw) {
    if (raw.isEmpty) return false;
    return _suspiciousPattern.hasMatch(raw);
  }

  static String sanitizePlainText(Object? raw, {int maxLength = 160}) {
    if (raw is! String) return '';
    final cleaned = raw
        .replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'javascript\s*:', caseSensitive: false), '')
        .replaceAll(RegExp(r'vbscript\s*:', caseSensitive: false), '')
        .replaceAll(RegExp(r'on[a-z]+\s*=', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.length <= maxLength
        ? cleaned
        : cleaned.substring(0, maxLength);
  }

  static String sanitizeEmail(Object? raw) {
    if (raw is! String) return '';
    final cleaned = raw
        .replaceAll(RegExp(r'''[\u0000-\u0020\u007F<>()"'\\,;:`]'''), '')
        .trim()
        .toLowerCase();
    return cleaned.length <= 254 ? cleaned : cleaned.substring(0, 254);
  }

  static String sanitizePhone(Object? raw) {
    if (raw is! String) return '';
    final cleaned = raw
        .replaceAll(RegExp(r'[^0-9+\-() ]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.length <= 24 ? cleaned : cleaned.substring(0, 24);
  }

  static String sanitizeCep(Object? raw) {
    if (raw is! String) return '';
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 8 ? digits.substring(0, 8) : digits;
    if (clipped.length > 5) {
      return '${clipped.substring(0, 5)}-${clipped.substring(5)}';
    }
    return clipped;
  }

  static bool isValidCoordinates(double? lat, double? lon) {
    if (lat == null || lon == null) return false;
    if (!lat.isFinite || !lon.isFinite) return false;
    return lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180;
  }

  /// Vale para senhas novas. Contas antigas com senha menor continuam entrando.
  static const int minPasswordLength = 8;

  static String? validatePasswordStrength(String password) {
    if (password.length < minPasswordLength) {
      return 'A senha deve ter pelo menos $minPasswordLength caracteres.';
    }
    if (password.length > 128) {
      return 'A senha não pode exceder 128 caracteres.';
    }
    return null;
  }

  /// Valida compatibilidade com `isValidPhotoField` de `firestore.rules`.
  static bool isValidPhotoField(String? value) {
    if (value == null || value.isEmpty) return true;
    if (value.length > 65000) return false;
    if (_jpegDataUrlPattern.hasMatch(value)) return true;
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        !value.contains(RegExp(r'[\s<>"]'));
  }

  /// Remove acentos e normaliza para comparacoes textuais offline/IBGE/CEP.
  static String normalizeSearchText(String? input) {
    if (input == null || input.isEmpty) return '';
    const withDiacritics = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ';
    const withoutDiacritics = 'aaaaaaceeeeiiiinooooouuuuyyAAAAAACEEEEIIIINOOOOOUUUUY';
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      final idx = withDiacritics.indexOf(ch);
      buffer.write(idx >= 0 ? withoutDiacritics[idx] : ch);
    }
    return buffer
        .toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Normaliza sigla ou nome completo de estado brasileiro para UF estrita (2 letras).
  /// Nunca retorna "ALL"; vazio/invalido retorna `''`.
  static String normalizeBrazilianUf(String? raw, {String? isoCode}) {
    if (isoCode != null && isoCode.trim().isNotEmpty) {
      final isoMatch = RegExp(r'^BR-([A-Z]{2})$', caseSensitive: false)
          .firstMatch(isoCode.trim());
      if (isoMatch != null) {
        final code = isoMatch.group(1)!.toUpperCase();
        if (validBrazilUfs.contains(code)) return code;
      }
    }
    if (raw == null || raw.trim().isEmpty) return '';
    final normalized = normalizeSearchText(raw);
    if (normalized.isEmpty) return '';

    final upper = normalized.toUpperCase();
    if (validBrazilUfs.contains(upper)) return upper;

    final byName = _brazilStateNameToUf[normalized];
    if (byName != null) return byName;

    final rawUpper = raw.trim().toUpperCase();
    final suffixMatch = RegExp(r'(?:^|[\s\-·,/])([A-Z]{2})$').firstMatch(rawUpper);
    if (suffixMatch != null) {
      final candidate = suffixMatch.group(1)!;
      if (validBrazilUfs.contains(candidate)) return candidate;
    }

    return '';
  }

  /// Distancia geografica Haversine (km) com 1 casa decimal.
  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    double toRad(double deg) => deg * math.pi / 180.0;
    const earthRadiusKm = 6371.0;
    final dLat = toRad(lat2 - lat1);
    final dLon = toRad(lon2 - lon1);
    final sinLat = math.sin(dLat / 2);
    final sinLon = math.sin(dLon / 2);
    final a = sinLat * sinLat +
        math.cos(toRad(lat1)) * math.cos(toRad(lat2)) * sinLon * sinLon;
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(math.max(0, 1 - a)));
    return (earthRadiusKm * c * 10).roundToDouble() / 10;
  }

  static String degToCardinalPt(double deg) {
    const dirs = ['N', 'NE', 'L', 'SE', 'S', 'SO', 'O', 'NO'];
    final normalized = ((deg % 360) + 360) % 360;
    return dirs[(normalized / 45).round() % 8];
  }

  /// Parsing numerico defensivo para DTOs JSON heterogeneos.
  static double? parseDouble(Object? raw) {
    if (raw is num) {
      final val = raw.toDouble();
      return val.isFinite ? val : null;
    }
    if (raw is String) {
      final cleaned = raw.trim().replaceAll(',', '.');
      if (cleaned.isEmpty) return null;
      final parsed = double.tryParse(cleaned);
      return (parsed != null && parsed.isFinite) ? parsed : null;
    }
    return null;
  }

  static int? parseInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num && raw.isFinite) return raw.round();
    if (raw is String) {
      final cleaned = raw.trim();
      return int.tryParse(cleaned) ?? parseDouble(cleaned)?.round();
    }
    return null;
  }

  static String sanitizeSafeId(String raw, {int maxLength = 64}) {
    final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return cleaned.length <= maxLength
        ? cleaned
        : cleaned.substring(0, maxLength);
  }
}
