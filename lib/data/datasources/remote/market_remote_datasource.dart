import 'package:intl/intl.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../core/utils/result.dart';
import '../../models/ceasa_models.dart';
import '../../models/market_models.dart';
import '../local/ceasa_reference_db.dart';

/// DataSource remoto de mercado v2.15.0 (`07-arquitetura-completa-e-port-flutter.md`):
/// - AwesomeAPI (USD/EUR ao vivo + historico 15 dias)
/// - Rotas Vercel CDN (`/api/market-coffee`, `/api/market-grains`, `/api/market-livestock`)
/// - Espelho diario CEASA-ES (`/data/ceasa-es-latest.json`, ~4,4 kB gzip)
/// Sem precos congelados em falha de rede.
class MarketRemoteDataSource {
  MarketRemoteDataSource(this._client);

  final AppDioClient _client;
  final NumberFormat _brlFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
    decimalDigits: 2,
  );

  Future<Result<LiveMarketCachePayload>> fetchMarketPayload({
    LiveMarketCachePayload? previous,
  }) async {
    final results = await Future.wait([
      _client.getJsonWithRetry(
        'https://economia.awesomeapi.com.br/json/last/USD-BRL,EUR-BRL',
        timeout: const Duration(milliseconds: 6500),
      ),
      _client.getJsonWithRetry(
        'https://economia.awesomeapi.com.br/json/daily/USD-BRL/15',
        timeout: const Duration(milliseconds: 6500),
      ),
      _client.getJsonWithRetry(
        'https://economia.awesomeapi.com.br/json/daily/EUR-BRL/15',
        timeout: const Duration(milliseconds: 6500),
      ),
      _client.getJsonWithRetry(
        'https://manejocerto.app.br/api/market-livestock',
        timeout: const Duration(milliseconds: 7000),
        maxAttempts: 1,
      ),
      _client.getJsonWithRetry(
        'https://manejocerto.app.br/api/market-grains',
        timeout: const Duration(milliseconds: 7000),
        maxAttempts: 1,
      ),
      _client.getJsonWithRetry(
        'https://manejocerto.app.br/api/market-coffee',
        timeout: const Duration(milliseconds: 7000),
        maxAttempts: 1,
      ),
      _client.getJsonWithRetry(
        'https://manejocerto.app.br/data/ceasa-es-latest.json',
        timeout: const Duration(milliseconds: 7000),
        maxAttempts: 1,
      ),
    ]);

    final lastFx = _unwrapMap(results[0]);
    final usdHistRaw = _unwrapValue(results[1]);
    final eurHistRaw = _unwrapValue(results[2]);
    final livestockMap = _unwrapMap(results[3]);
    final grainsMap = _unwrapMap(results[4]);
    final coffeeMap = _unwrapMap(results[5]);
    final ceasaMap = _unwrapMap(results[6]);

    final usdQuote = RawCurrencyQuote.tryFromAwesomeJson(lastFx?['USDBRL']);
    final eurQuote = RawCurrencyQuote.tryFromAwesomeJson(lastFx?['EURBRL']);

    final usd = usdQuote != null
        ? usdQuote.copyWith(history7d: parseAwesomeHistory(usdHistRaw))
        : previous?.usd;
    final eur = eurQuote != null
        ? eurQuote.copyWith(history7d: parseAwesomeHistory(eurHistRaw))
        : previous?.eur;

    final cepeaArabica = RawCommoditySeries.tryFromApiJson(
      coffeeMap?['arabica'],
      defaultSource: 'CEPEA/ESALQ (CC BY-NC 4.0)',
      formatValue: _brlFormat.format,
      minValidValue: 100,
    );
    final cepeaRobusta = RawCommoditySeries.tryFromApiJson(
      coffeeMap?['robusta'],
      defaultSource: 'CEPEA/ESALQ (CC BY-NC 4.0)',
      formatValue: _brlFormat.format,
      minValidValue: 100,
    );

    final grainsFallback = grainsMap?['painelFallback'] is Map<String, dynamic>
        ? grainsMap!['painelFallback'] as Map<String, dynamic>
        : null;
    final weeklySoja = RawCommoditySeries.tryFromWeeklyPanel(
      grainsFallback?['soja'],
      minValidValue: 10,
    );
    final weeklyMilho = RawCommoditySeries.tryFromWeeklyPanel(
      grainsFallback?['milho'],
      minValidValue: 10,
    );
    // O painel traz o trigo por saca de 60 kg; a tela mostra por tonelada.
    final weeklyTrigo = RawCommoditySeries.tryFromWeeklyPanel(
      grainsFallback?['trigo'],
      minValidValue: 50,
      perTon: true,
    );
    final cepeaSoja = RawCommoditySeries.tryFromApiJson(
          grainsMap?['sojaParanagua'],
          defaultSource: 'CEPEA/ESALQ (CC BY-NC 4.0)',
          formatValue: _brlFormat.format,
          minValidValue: 10,
        ) ??
        RawCommoditySeries.tryFromApiJson(
          grainsMap?['sojaParana'],
          defaultSource: 'CEPEA/ESALQ (CC BY-NC 4.0)',
          formatValue: _brlFormat.format,
          minValidValue: 10,
          regionLabel: 'Paraná (PR)',
        );
    final cepeaMilho = RawCommoditySeries.tryFromApiJson(
      grainsMap?['milhoCampinas'],
      defaultSource: 'CEPEA/ESALQ (CC BY-NC 4.0)',
      formatValue: _brlFormat.format,
      minValidValue: 10,
    );
    final cepeaTrigo = RawCommoditySeries.tryFromApiJson(
      grainsMap?['trigoParana'],
      defaultSource: 'CEPEA/ESALQ · proxy de insumo',
      formatValue: _brlFormat.format,
      minValidValue: 50,
    );

    final milhoFallbackMap = grainsFallback?['milho'] is Map<String, dynamic>
        ? grainsFallback!['milho'] as Map<String, dynamic>
        : null;
    final sojaFallbackMap = grainsFallback?['soja'] is Map<String, dynamic>
        ? grainsFallback!['soja'] as Map<String, dynamic>
        : null;
    final liveMilhoEsValue = InputSanitizer.parseDouble(milhoFallbackMap?['esValue']);
    final liveMilhoEsDate = milhoFallbackMap?['weekDate']?.toString();
    final liveSojaEsValue = InputSanitizer.parseDouble(sojaFallbackMap?['esValue']);
    final liveSojaEsDate = sojaFallbackMap?['weekDate']?.toString();

    final msMap = livestockMap?['matoGrossoDoSul'] is Map<String, dynamic>
        ? livestockMap!['matoGrossoDoSul'] as Map<String, dynamic>
        : null;
    final liveBoiMsValue = InputSanitizer.parseDouble(msMap?['value']);

    final livestockFallback =
        livestockMap?['painelFallback'] is Map<String, dynamic>
            ? livestockMap!['painelFallback'] as Map<String, dynamic>
            : null;
    final cepeaBoi = RawCommoditySeries.tryFromApiJson(
          livestockMap?['cepeaSpot'],
          defaultSource: 'CEPEA/ESALQ (CC BY-NC 4.0)',
          formatValue: _brlFormat.format,
          minValidValue: 50,
        ) ??
        RawCommoditySeries.tryFromApiJson(
          livestockMap?['cepeaTerm'],
          defaultSource: 'CEPEA/ESALQ (CC BY-NC 4.0)',
          formatValue: _brlFormat.format,
          minValidValue: 50,
          regionLabel: 'São Paulo (SP) · a prazo',
        ) ??
        RawCommoditySeries.tryFromApiJson(
          livestockMap?['saoPaulo'],
          defaultSource: 'AgroDoc AI (CC-BY-4.0)',
          formatValue: _brlFormat.format,
          minValidValue: 50,
          regionLabel: 'São Paulo (SP)',
        ) ??
        RawCommoditySeries.tryFromApiJson(
          livestockMap?['matoGrossoDoSul'],
          defaultSource: 'AgroDoc AI (CC-BY-4.0)',
          formatValue: _brlFormat.format,
          minValidValue: 50,
          regionLabel: 'Mato Grosso do Sul (MS)',
        );
    // No boi, o proprio `painelFallback` ja e a cotacao.
    final weeklyBoi = RawCommoditySeries.tryFromWeeklyPanel(
      livestockFallback,
      minValidValue: 50,
    );

    // Sem o indicador diario, vale o mais novo entre o ultimo valor salvo e a
    // media semanal do painel.
    final soja = cepeaSoja ??
        RawCommoditySeries.newest(previous?.cepeaSojaParanagua, weeklySoja);
    final milho = cepeaMilho ??
        RawCommoditySeries.newest(previous?.cepeaMilhoCampinas, weeklyMilho);
    final trigo = cepeaTrigo ??
        RawCommoditySeries.newest(previous?.cepeaTrigoParana, weeklyTrigo);
    final boi = cepeaBoi ??
        RawCommoditySeries.newest(previous?.cepeaBoiSpot, weeklyBoi);

    final ceasaSnapshot = CeasaEsSnapshot.tryFromJson(ceasaMap);

    final updatedAt = (cepeaArabica?.quoteDate ??
            soja?.quoteDate ??
            boi?.quoteDate ??
            ceasaSnapshot?.quoteDate)
        ?.toString();

    if (lastFx == null &&
        livestockMap == null &&
        grainsMap == null &&
        coffeeMap == null &&
        ceasaSnapshot == null) {
      final firstFailure = results.whereType<Failure<Object?>>().firstOrNull;
      return Failure(
        firstFailure?.error ??
            const AppFailure(
              kind: AppFailureKind.unknown,
              message: 'Fontes de mercado indisponíveis no momento.',
            ),
      );
    }

    return Success(
      LiveMarketCachePayload(
        usd: usd,
        eur: eur,
        liveAgroUpdatedAt: updatedAt ?? previous?.liveAgroUpdatedAt,
        liveSojaPerSaca: soja?.value ?? previous?.liveSojaPerSaca,
        liveMilhoPerSaca: milho?.value ?? previous?.liveMilhoPerSaca,
        liveBoiGordoArroba: boi?.value ?? previous?.liveBoiGordoArroba,
        liveBoiMsValue: liveBoiMsValue ?? previous?.liveBoiMsValue,
        liveMilhoEsValue: liveMilhoEsValue ?? previous?.liveMilhoEsValue,
        liveMilhoEsDate: liveMilhoEsDate ?? previous?.liveMilhoEsDate,
        liveSojaEsValue: liveSojaEsValue ?? previous?.liveSojaEsValue,
        liveSojaEsDate: liveSojaEsDate ?? previous?.liveSojaEsDate,
        cepeaArabica: cepeaArabica ?? previous?.cepeaArabica,
        cepeaRobusta: cepeaRobusta ?? previous?.cepeaRobusta,
        cepeaSojaParanagua: soja,
        cepeaMilhoCampinas: milho,
        cepeaTrigoParana: trigo,
        cepeaBoiSpot: boi,
        ceasaSnapshot: ceasaSnapshot ?? previous?.ceasaSnapshot,
        syncedAtUtc: DateTime.now().toUtc(),
      ),
    );
  }

  List<MarketChartPoint> parseAwesomeHistory(Object? rawList) {
    if (rawList is! List || rawList.isEmpty) return const [];
    final chronological = rawList.reversed.toList(growable: false);
    final points = <MarketChartPoint>[];
    for (var i = 0; i < chronological.length; i++) {
      final entry = chronological[i];
      if (entry is! Map<String, dynamic>) continue;
      final bid = InputSanitizer.parseDouble(entry['bid']);
      if (bid == null || bid <= 0) continue;
      final ts = InputSanitizer.parseInt(entry['timestamp']);
      final label = i == chronological.length - 1
          ? 'Hoje'
          : (ts != null
              ? _formatDayMonth(ts)
              : (i < CeasaReferenceDb.fallbackDayLabels.length
                  ? CeasaReferenceDb.fallbackDayLabels[i]
                  : 'D${i + 1}'));
      final rounded = (bid * 100).round() / 100;
      points.add(
        MarketChartPoint(
          label: label,
          value: rounded,
          formattedValue: _brlFormat.format(bid),
        ),
      );
    }
    return points;
  }

  String _formatDayMonth(int epochSec) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochSec * 1000, isUtc: true)
        .subtract(const Duration(hours: 3));
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}';
  }

  Object? _unwrapValue(Result<Object?> result) =>
      result is Success<Object?> ? result.value : null;

  Map<String, dynamic>? _unwrapMap(Result<Object?> result) {
    final value = _unwrapValue(result);
    return value is Map<String, dynamic> ? value : null;
  }
}
