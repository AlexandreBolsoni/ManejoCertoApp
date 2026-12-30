/// Serie de cambio usada apenas quando nao ha leitura nem cache (exibida como
/// "Referência") e rotulos de dia para graficos sem data.
class CeasaReferenceDb {
  const CeasaReferenceDb._();

  static const List<String> fallbackDayLabels = [
    'D-6',
    'D-5',
    'D-4',
    'D-3',
    'D-2',
    'Ontem',
    'Hoje',
  ];

  static const Map<String, List<double>> referenceSeries = {
    'usd': [5.58, 5.61, 5.65, 5.71, 5.75, 5.78, 5.83],
    'eur': [6.09, 6.14, 6.18, 6.24, 6.31, 6.35, 6.39],
  };
}
