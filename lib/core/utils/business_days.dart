/// Calendario de dias uteis (feriados nacionais e de mercado) usado para saber
/// se uma cotacao diaria ainda e a mais recente possivel.
class BusinessDays {
  const BusinessDays._();

  static const Set<(int month, int day)> _fixedHolidays = {
    (1, 1),
    (4, 21),
    (5, 1),
    (9, 7),
    (10, 12),
    (11, 2),
    (11, 15),
    (11, 20),
    (12, 25),
  };

  static bool isBusinessDay(DateTime date) {
    if (date.weekday >= DateTime.saturday) return false;
    if (_fixedHolidays.contains((date.month, date.day))) return false;
    final sinceEaster = _dayOnly(date).difference(_easter(date.year)).inDays;
    // Carnaval (segunda e terca), Sexta-feira Santa e Corpus Christi.
    return !const {-48, -47, -2, 60}.contains(sinceEaster);
  }

  /// Ultimo dia util anterior a [date]. O indicador do dia so sai no fim da
  /// tarde, entao o fechamento do dia util anterior ainda conta como atual.
  static DateTime previousBusinessDay(DateTime date) {
    var day = _dayOnly(date).subtract(const Duration(days: 1));
    while (!isBusinessDay(day)) {
      day = day.subtract(const Duration(days: 1));
    }
    return day;
  }

  /// Indica se [quoteDate] (AAAA-MM-DD…) e do ultimo dia util ou mais nova,
  /// considerando o horario de Brasilia.
  static bool isCurrentQuote(String? quoteDate, {required DateTime nowUtc}) {
    final match =
        RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(quoteDate?.trim() ?? '');
    if (match == null) return false;
    final day = DateTime.utc(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
    final brasilia = nowUtc.toUtc().subtract(const Duration(hours: 3));
    return !day.isBefore(previousBusinessDay(brasilia));
  }

  static DateTime _dayOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  /// Domingo de Pascoa pelo algoritmo gregoriano anonimo.
  static DateTime _easter(int year) {
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final h = (19 * a + b - b ~/ 4 - (b - (b + 8) ~/ 25 + 1) ~/ 3 + 15) % 30;
    final l = (32 + 2 * (b % 4) + 2 * (c ~/ 4) - h - c % 4) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = (h + l - 7 * m + 114) % 31 + 1;
    return DateTime.utc(year, month, day);
  }
}
