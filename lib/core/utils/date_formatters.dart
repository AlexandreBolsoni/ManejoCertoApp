import 'package:intl/intl.dart';

/// Formatadores pt-BR consistentes com `DashboardLayout.tsx` e APIs do `ManejoCerto/`.
class AppDateFormatters {
  const AppDateFormatters._();

  static final DateFormat _dayMonthTime = DateFormat('dd/MM \'às\' HH:mm', 'pt_BR');
  static final DateFormat _hourMinute = DateFormat('HH:mm', 'pt_BR');
  static final DateFormat _dayMonthYearTime = DateFormat(
    'dd/MM/yyyy \'às\' HH:mm',
    'pt_BR',
  );

  /// Exibe `dd/MM às HH:mm` (ex.: aviso discreto offline / última atualização).
  static String formatLastSyncCompact(DateTime? timestamp) {
    if (timestamp == null) return '';
    return _dayMonthTime.format(timestamp.toLocal());
  }

  /// Exibe `HH:mm`.
  static String formatClock(DateTime timestamp) {
    return _hourMinute.format(timestamp.toLocal());
  }

  /// Exibe `dd/MM/yyyy às HH:mm` (ex.: vigência de alertas).
  static String formatAlertDateTime(DateTime timestamp) {
    return _dayMonthYearTime.format(timestamp.toLocal());
  }

  /// Formata idade relativa de cache em portugues natural.
  static String formatRelativeAge(DateTime timestamp, {DateTime? now}) {
    final reference = (now ?? DateTime.now()).toUtc();
    final target = timestamp.toUtc();
    final diff = reference.difference(target);

    if (diff.isNegative || diff.inMinutes < 1) {
      return 'agora mesmo';
    }
    if (diff.inMinutes < 60) {
      return 'há ${diff.inMinutes} min';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return h == 1 ? 'há 1 hora' : 'há $h horas';
    }
    return 'em ${formatLastSyncCompact(target)}';
  }
}
