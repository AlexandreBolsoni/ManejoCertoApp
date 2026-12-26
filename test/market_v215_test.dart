import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/market/crop_market_matcher.dart';
import 'package:manejo_certo/data/datasources/remote/market_remote_datasource.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/models/ceasa_models.dart';
import 'package:manejo_certo/data/models/market_models.dart';
import 'package:manejo_certo/data/repositories/market_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockMarketRemote extends Mock implements MarketRemoteDataSource {}

void main() {
  group('CropMarketMatcher (anti-falso-positivo v2.15.0)', () {
    const cacaoFish = CeasaLiveItem(
      key: 'cacao',
      name: 'CACAO FRESCO',
      unit: 'KG',
      min: 20,
      mc: 22,
      max: 25,
      situation: CeasaSituation.me,
    );
    const uvaPassa = CeasaLiveItem(
      key: 'uva-passas',
      name: 'UVA PASSAS ESCURA',
      unit: 'KG',
      min: 18,
      mc: 20,
      max: 22,
      situation: CeasaSituation.me,
    );
    const uvaFresca = CeasaLiveItem(
      key: 'uva-italia',
      name: 'UVA ITALIA',
      unit: 'KG',
      min: 8,
      mc: 10,
      max: 12,
      situation: CeasaSituation.mfi,
    );
    const farinhaMandioca = CeasaLiveItem(
      key: 'far-mandioca',
      name: 'FAR.DE MANDIOCA TORRADA',
      unit: 'KG',
      min: 6,
      mc: 7,
      max: 8,
      situation: CeasaSituation.me,
    );
    const mandiocaInNatura = CeasaLiveItem(
      key: 'mandioca-raiz',
      name: 'MANDIOCA COM CASCA',
      unit: 'KG',
      min: 3,
      mc: 3.5,
      max: 4,
      situation: CeasaSituation.mfr,
    );

    test('bloqueia CACAO (peixe), UVA PASSAS e FAR.DE MANDIOCA', () {
      expect(CropMarketMatcher.itemMatchesCrop(cacaoFish, 'Cacau'), isFalse);
      expect(CropMarketMatcher.itemMatchesCrop(uvaPassa, 'Uva'), isFalse);
      expect(CropMarketMatcher.itemMatchesCrop(uvaFresca, 'Uva'), isTrue);
      expect(
        CropMarketMatcher.itemMatchesCrop(farinhaMandioca, 'Mandioca'),
        isFalse,
      );
      expect(
        CropMarketMatcher.itemMatchesCrop(mandiocaInNatura, 'Mandioca'),
        isTrue,
      );
    });

    test('filtra variedades especificas de Banana sem misturar e agrupa Tomate generico', () {
      const bananaTerra = CeasaLiveItem(
        key: 'b-terra',
        name: 'BANANA TERRA CLIM EXTRA',
        unit: 'KG',
        min: 5.0,
        mc: 5.5,
        max: 6.0,
        situation: CeasaSituation.me,
      );
      const bananaPrata = CeasaLiveItem(
        key: 'b-prata',
        name: 'BANANA PRATA CLIM EXT',
        unit: 'KG',
        min: 4.0,
        mc: 4.5,
        max: 5.0,
        situation: CeasaSituation.mfi,
      );
      const bananaNanica = CeasaLiveItem(
        key: 'b-nanica',
        name: 'BANANA NANICA CLIM EXTRA',
        unit: 'KG',
        min: 3.0,
        mc: 3.5,
        max: 4.0,
        situation: CeasaSituation.mfr,
      );
      const bananaMaca = CeasaLiveItem(
        key: 'b-maca',
        name: 'BANANA MACA CLIM EXT',
        unit: 'KG',
        min: 6.0,
        mc: 6.5,
        max: 7.0,
        situation: CeasaSituation.me,
      );
      const tomateCereja = CeasaLiveItem(
        key: 'tom-cereja',
        name: 'TOMATE CEREJA',
        unit: 'KG',
        min: 9.0,
        mc: 10.0,
        max: 11.0,
        situation: CeasaSituation.me,
      );
      const tomateLongaVida = CeasaLiveItem(
        key: 'tom-lv',
        name: 'TOMATE LONGA VIDA EXTRA AA',
        unit: 'KG',
        min: 4.0,
        mc: 5.0,
        max: 6.0,
        situation: CeasaSituation.mfi,
      );
      const farDeMandioca = CeasaLiveItem(
        key: 'far-de-mandioca',
        name: 'FAR.DE MANDIOCA',
        unit: 'KG',
        min: 6.0,
        mc: 6.5,
        max: 7.0,
        situation: CeasaSituation.me,
      );

      // Banana da Terra -> apenas TERRA!
      expect(CropMarketMatcher.itemMatchesCrop(bananaTerra, 'Banana da Terra'), isTrue);
      expect(CropMarketMatcher.itemMatchesCrop(bananaPrata, 'Banana da Terra'), isFalse);
      expect(CropMarketMatcher.itemMatchesCrop(bananaNanica, 'Banana da Terra'), isFalse);
      expect(CropMarketMatcher.itemMatchesCrop(bananaMaca, 'Banana da Terra'), isFalse);

      // Banana Prata -> apenas PRATA!
      expect(CropMarketMatcher.itemMatchesCrop(bananaPrata, 'Banana Prata'), isTrue);
      expect(CropMarketMatcher.itemMatchesCrop(bananaTerra, 'Banana Prata'), isFalse);

      // Banana generica -> todas as variedades
      expect(CropMarketMatcher.itemMatchesCrop(bananaTerra, 'Banana'), isTrue);
      expect(CropMarketMatcher.itemMatchesCrop(bananaPrata, 'Banana'), isTrue);

      // Tomate generico -> agrupa todas as variedades frescas
      expect(CropMarketMatcher.itemMatchesCrop(tomateCereja, 'Tomate'), isTrue);
      expect(CropMarketMatcher.itemMatchesCrop(tomateLongaVida, 'Tomate'), isTrue);

      // FAR.DE MANDIOCA (com ponto) bloqueada para Mandioca/Aipim
      expect(CropMarketMatcher.itemMatchesCrop(farDeMandioca, 'Mandioca'), isFalse);
      expect(CropMarketMatcher.itemMatchesCrop(farDeMandioca, 'Aipim'), isFalse);
    });
  });

  group('CeasaEsSnapshot e MarketRepository v2.15.0', () {
    test('converte apenas itens vendidos em KG pelos fatores oficiais', () {
      final snap = CeasaEsSnapshot.tryFromJson({
        'source': 'CEASA-ES',
        'marketCode': '211',
        'quoteDate': '2026-12-22',
        'items': [
          {
            'key': 'banana-terra',
            'name': 'BANANA TERRA CLIM EXTRA',
            'unit': 'KG',
            'min': 5.0,
            'mc': 5.5,
            'max': 6.0,
            'situation': 'ME',
          },
          {
            'key': 'alface',
            'name': 'ALFACE CRESPA',
            'unit': 'DZ',
            'min': 18.0,
            'mc': 20.0,
            'max': 22.0,
            'situation': 'MFI',
          },
        ],
      });

      expect(snap, isNotNull);
      expect(snap!.itemCount, 2);
      final banana = snap.items[0];
      expect(banana.convertedMc(CeasaUnitFactor.cx20), 110.0);
      expect(banana.convertedMc(CeasaUnitFactor.ton1000), 5500.0);
      final alface = snap.items[1];
      expect(alface.isPerKg, isFalse);
      expect(alface.convertedMc(CeasaUnitFactor.cx20), 20.0);
    });

    test('nao exibe preco congelado para commodities sem API/cache e calcula paridade US\$/t',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = MarketRepository(
        db: db,
        remote: _MockMarketRemote(),
        isOnline: () => false,
        isDataSaverActive: () => false,
      );

      final emptyOverview = repo.buildOverview(null);
      final arabicaEmpty =
          emptyOverview.nationalQuotes.firstWhere((q) => q.id == 'nat-cafe-arabica');
      expect(arabicaEmpty.isLiveApi, isFalse);
      expect(arabicaEmpty.price, 'Sem cotação atual');
      expect(emptyOverview.exteriorQuotes, isEmpty);

      final liveOverview = repo.buildOverview(
        LiveMarketCachePayload(
          syncedAtUtc: DateTime.utc(2026, 12, 22, 18, 0),
          usd: const RawCurrencyQuote(
            bid: 5.5,
            high: 5.55,
            low: 5.45,
            pctChange: 0.25,
          ),
          cepeaArabica: const RawCommoditySeries(
            value: 1700.0,
            usdValue: 300.0,
            dailyPctChange: 0.84,
            sourceLabel: 'CEPEA/ESALQ (CC BY-NC 4.0)',
          ),
        ),
      );
      final extArabica = liveOverview.exteriorQuotes
          .firstWhere((q) => q.id == 'ext-arabica-ton');
      expect(extArabica.rawValue, closeTo(5000.0, 0.1));
      expect(extArabica.isUsdSeries, isTrue);

      // Referencias regionais (MS AgroDoc, ES Painel) e quoteDate em history
      final regOverview = repo.buildOverview(
        LiveMarketCachePayload(
          syncedAtUtc: DateTime.utc(2026, 12, 26, 18, 0),
          liveBoiMsValue: 390.0,
          liveMilhoEsValue: 80.4,
          liveMilhoEsDate: '2026-12-14',
          cepeaBoiSpot: const RawCommoditySeries(
            value: 395.2,
            dailyPctChange: 0.30,
            quoteDate: '2026-12-23',
            sourceLabel: 'CEPEA/ESALQ',
          ),
          cepeaMilhoCampinas: const RawCommoditySeries(
            value: 65.92,
            dailyPctChange: 0.08,
            quoteDate: '2026-12-23',
            sourceLabel: 'CEPEA/ESALQ',
          ),
          cepeaTrigoParana: RawCommoditySeries.tryFromApiJson(
            {
              'value': 1600.49,
              'dailyPctChange': 0.15,
              'monthlyPctChange': 1.17,
              'quoteDate': '2026-12-23',
              'history': [
                {'quoteDate': '2026-12-22', 'value': 1598.0},
                {'quoteDate': '2026-12-23', 'value': 1600.49},
              ],
            },
            defaultSource: 'CEPEA/ESALQ · proxy de insumo',
            formatValue: (v) => 'R\$ ${v.toStringAsFixed(2)}',
          ),
        ),
      );
      final boi = regOverview.nationalQuotes.firstWhere((q) => q.id == 'nat-boi-gordo');
      expect(boi.regionalRefLabel, 'MS · AgroDoc');
      expect(boi.regionalRefPrice, contains('390,00'));

      final milho = regOverview.nationalQuotes.firstWhere((q) => q.id == 'nat-milho-saca');
      expect(milho.regionalRefLabel, 'ES (14/12)');
      expect(milho.regionalRefPrice, contains('80,40'));

      final trigo = regOverview.nationalQuotes.firstWhere((q) => q.id == 'nat-trigo-ton');
      expect(trigo.series.last.label, '23/12');
      expect(trigo.quoteDate, '23/12/2026');
    });
  });
}
