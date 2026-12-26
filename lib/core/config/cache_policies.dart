/// Politicas centralizadas de TTL e backoff (espelha `MIGRATION_BLUEPRINT.md` §6.6 e §8).
class CachePolicies {
  const CachePolicies._();

  /// Open-Meteo multi-modelo (OS-2026-04-R1): ciclos NWP rodam a cada 6h;
  /// 60 min normal / 120 min Eco reduzem cota fracionaria sem perda de frescor.
  static const Duration forecastTtl = Duration(minutes: 60);
  static const Duration forecastEcoTtl = Duration(minutes: 120);

  /// MET Norway Locationforecast 2.0 (fallback fora da regiao nordica):
  /// documentacao oficial recomenda intervalo minimo >= 3h e respeito ao header `Expires`.
  static const Duration metNorwayMinFallbackTtl = Duration(hours: 3);

  /// Limites maximos de idade do snapshot para decisao agronômica segura.
  static const Duration maxAgeForSprayDecision = Duration(hours: 12);
  static const Duration maxAgeForIrrigationDecision = Duration(hours: 24);
  static const Duration staleWarningAge = Duration(hours: 3);

  static const Duration alertsTtl = Duration(minutes: 15);
  static const Duration alertsEcoTtl = Duration(minutes: 30);

  static const Duration rainViewerTtl = Duration(minutes: 10);
  static const Duration rainViewerEcoTtl = Duration(minutes: 20);

  static const Duration spatialGridTtl = Duration(minutes: 15);
  static const Duration spatialGridEcoTtl = Duration(minutes: 30);

  static const Duration marketTtl = Duration(minutes: 20);
  static const Duration marketEcoTtl = Duration(minutes: 60);

  static const Duration postalGeocodingTtl = Duration(days: 30);
  static const Duration ibgeTerritoryTtl = Duration(days: 90);

  /// Tombstone de exclusao de alertas sincronizado entre dispositivos (Q6).
  static const Duration alertDeleteTombstoneTtl = Duration(days: 3);

  /// Cooldown apos HTTP 429 da Open-Meteo (evita rajadas de retry).
  static const Duration openMeteoRateLimitCooldown = Duration(seconds: 65);

  /// Limite maximo de tentativas automaticas na outbox antes de `failed_permanent`.
  static const int outboxMaxAttempts = 6;

  static Duration effectiveForecastTtl({required bool dataSaver}) =>
      dataSaver ? forecastEcoTtl : forecastTtl;

  static Duration effectiveAlertsTtl({required bool dataSaver}) =>
      dataSaver ? alertsEcoTtl : alertsTtl;

  static Duration effectiveRainViewerTtl({required bool dataSaver}) =>
      dataSaver ? rainViewerEcoTtl : rainViewerTtl;

  static Duration effectiveSpatialGridTtl({required bool dataSaver}) =>
      dataSaver ? spatialGridEcoTtl : spatialGridTtl;

  static Duration effectiveMarketTtl({required bool dataSaver}) =>
      dataSaver ? marketEcoTtl : marketTtl;
}
