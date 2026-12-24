/// Parsing e formatacao defensiva de timestamps de alertas oficiais
/// no fuso de Brasilia (`-03:00`), portado de `weatherProviders.api.ts:207-381`.
class AlertTimeParser {
  const AlertTimeParser._();

  static final RegExp _hasOffset = RegExp(r'[zZ]|[+-]\d{2}:?\d{2}$');
  static final RegExp _isoNoTz = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:[T\s](\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
  );
  static final RegExp _brFormat = RegExp(
    r'^(\d{1,2})/(\d{1,2})/(\d{4})(?:[T\s,]+(?:às\s*)?(\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
    caseSensitive: false,
  );

  /// Converte strings ISO/BR sem offset assumindo BRT (`-03:00`) para `DateTime` UTC.
  static DateTime? parseAlertTimestampBrtUtc(
    Object? raw, {
    bool isEndBoundary = false,
  }) {
    if (raw == null) return null;
    if (raw is DateTime) return raw.toUtc();
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw, isUtc: true);
    }

    final trimmed = raw.toString().trim();
    if (trimmed.isEmpty) return null;

    if (_hasOffset.hasMatch(trimmed)) {
      return DateTime.tryParse(trimmed)?.toUtc();
    }

    final isoMatch = _isoNoTz.firstMatch(trimmed);
    if (isoMatch != null) {
      final y = isoMatch.group(1)!;
      final m = isoMatch.group(2)!;
      final d = isoMatch.group(3)!;
      final hasTime = isoMatch.group(4) != null && isoMatch.group(5) != null;
      final hh = hasTime
          ? isoMatch.group(4)!.padLeft(2, '0')
          : (isEndBoundary ? '23' : '00');
      final mm = hasTime
          ? isoMatch.group(5)!.padLeft(2, '0')
          : (isEndBoundary ? '59' : '00');
      final ss = isoMatch.group(6) != null
          ? isoMatch.group(6)!.padLeft(2, '0')
          : (isEndBoundary ? '59' : '00');
      return DateTime.tryParse('$y-$m-${d}T$hh:$mm:$ss-03:00')?.toUtc();
    }

    final brMatch = _brFormat.firstMatch(trimmed);
    if (brMatch != null) {
      final d = brMatch.group(1)!.padLeft(2, '0');
      final m = brMatch.group(2)!.padLeft(2, '0');
      final y = brMatch.group(3)!;
      final hasTime = brMatch.group(4) != null && brMatch.group(5) != null;
      final hh = hasTime
          ? brMatch.group(4)!.padLeft(2, '0')
          : (isEndBoundary ? '23' : '00');
      final mm = hasTime
          ? brMatch.group(5)!.padLeft(2, '0')
          : (isEndBoundary ? '59' : '00');
      final ss = brMatch.group(6) != null
          ? brMatch.group(6)!.padLeft(2, '0')
          : (isEndBoundary ? '59' : '00');
      return DateTime.tryParse('$y-$m-${d}T$hh:$mm:$ss-03:00')?.toUtc();
    }

    return DateTime.tryParse(trimmed)?.toUtc();
  }

  static String formatAlertDateTimePtBr(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final dt = parseAlertTimestampBrtUtc(raw);
    if (dt == null) return raw.trim();
    final brt = dt.subtract(const Duration(hours: 3));
    final d = brt.day.toString().padLeft(2, '0');
    final m = brt.month.toString().padLeft(2, '0');
    final y = brt.year;
    final hh = brt.hour.toString().padLeft(2, '0');
    final mm = brt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y às $hh:$mm';
  }

  /// Allowlist de URLs oficiais externas para evitar links arbitrarios em alertas.
  static const Set<String> _allowedOfficialHosts = {
    'alertas2.inmet.gov.br',
    'portal.inmet.gov.br',
    'www.gov.br',
    'www.snirh.gov.br',
    'www.ana.gov.br',
    'radarmeteorologico.com.br',
    'www.cemaden.gov.br',
  };

  static String resolveOfficialAlertUrl(String? rawUrl, {String? sourceHint}) {
    if (rawUrl != null && rawUrl.trim().isNotEmpty) {
      final uri = Uri.tryParse(rawUrl.trim());
      if (uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          _allowedOfficialHosts.contains(uri.host.toLowerCase())) {
        return uri.toString();
      }
    }
    final hint = (sourceHint ?? '').toLowerCase();
    if (hint.contains('defesa civil') && !hint.contains('inmet')) {
      return 'https://www.gov.br/mdr/pt-br/assuntos/protecao-e-defesa-civil';
    }
    if (hint.contains('ana') || hint.contains('hidro')) {
      return 'https://www.snirh.gov.br/hidroweb/';
    }
    return 'https://alertas2.inmet.gov.br/';
  }

  static bool isHourNightTime(
    int hour24, {
    String sunriseTime = '05:30',
    String sunsetTime = '18:15',
  }) {
    int parseMinutes(String clock, int fallback) {
      final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(clock);
      if (match == null) return fallback;
      return (int.tryParse(match.group(1)!) ?? 0) * 60 +
          (int.tryParse(match.group(2)!) ?? 0);
    }

    final sunriseHour = parseMinutes(sunriseTime, 330) / 60;
    final sunsetHour = parseMinutes(sunsetTime, 1095) / 60;
    return hour24 < sunriseHour.floor() || hour24 >= sunsetHour.ceil();
  }
}
