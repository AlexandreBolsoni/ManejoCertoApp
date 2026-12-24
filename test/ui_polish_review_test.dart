import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/core/market/crop_market_matcher.dart';
import 'package:manejo_certo/core/responsive/responsive_layout.dart';
import 'package:manejo_certo/core/sensors/device_compass_service.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/local/database_providers.dart';
import 'package:manejo_certo/data/models/auth_models.dart';
import 'package:manejo_certo/features/alerts/presentation/alerts_screen.dart';
import 'package:manejo_certo/features/auth/presentation/location_setup_screen.dart';
import 'package:manejo_certo/shared/widgets/weather_bento_widgets.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('Revisao visual e simetria', () {
    test('SavedLocationModel.individualCrops separa culturas concatenadas sem duplicar',
        () {
      final now = DateTime.now().toUtc();
      final loc = SavedLocationModel(
        id: 'loc-1',
        accountId: 'u1',
        cep: '29650-000',
        propertyName: 'Fazenda Santa Teresa',
        city: 'Santa Teresa',
        stateUf: 'ES',
        neighborhood: 'Centro',
        streetOrReference: 'Rod. ES-080',
        cropName: 'Café Conilon, Pimenta-do-reino, Cacau',
        crops: const ['Café Conilon', 'Banana'],
        areaHa: 12,
        latitude: -19.9352,
        longitude: -40.5988,
        registeredAtUtc: now,
        updatedAtUtc: now,
        isActive: true,
      );

      expect(
        loc.individualCrops,
        ['Café Conilon', 'Banana', 'Pimenta-do-reino', 'Cacau'],
      );
    });

    test('CropMarketMatcher.quoteMatchesCrop casa commodities nacionais/exterior', () {
      expect(
        CropMarketMatcher.quoteMatchesCrop('Café Conilon (ES)', 'Café Conilon'),
        isTrue,
      );
      expect(
        CropMarketMatcher.quoteMatchesCrop('Soja Paranaguá (sc 60kg)', 'Soja'),
        isTrue,
      );
      expect(
        CropMarketMatcher.quoteMatchesCrop('Boi Gordo (ES)', 'Café Conilon'),
        isFalse,
      );
    });

    testWidgets('AlertsScreen renderiza card de alerta vermelho e amarelo sem overflow',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      final now = DateTime.now().toUtc();
      await db.into(db.officialAlertsTable).insert(
            OfficialAlertsTableCompanion.insert(
              id: 'a-red',
              issuerOrg: 'INMET',
              event: 'Tempestade Severa',
              severity: 'Grande Perigo',
              level: 3,
              stateUf: 'ES',
              startsAtUtc: Value(now),
              endsAtUtc: Value(now.add(const Duration(hours: 6))),
              fetchedAtUtc: now,
              payloadJson: '{}',
            ),
          );
      await db.into(db.officialAlertsTable).insert(
            OfficialAlertsTableCompanion.insert(
              id: 'a-yellow',
              issuerOrg: 'INMET',
              event: 'Chuvas Intensas',
              severity: 'Perigo Potencial',
              level: 2,
              stateUf: 'ES',
              fetchedAtUtc: now,
              payloadJson: '{}',
            ),
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: AlertsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tempestade Severa'), findsOneWidget);
      expect(find.text('Chuvas Intensas'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    });

    testWidgets('AdaptiveBentoGrid distribui largura total na ultima linha incompleta',
        (tester) async {
      tester.view.physicalSize = const Size(900, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 900,
              child: AdaptiveBentoGrid(
                items: [
                  AdaptiveBentoItem(child: Text('A')),
                  AdaptiveBentoItem(child: Text('B')),
                  AdaptiveBentoItem(child: Text('C')),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final boxC = tester.renderObject<RenderBox>(find.text('C'));
      // Como ha 3 itens em 2 colunas, o item C ocupa 100% da ultima linha (sem vao vazio).
      expect(boxC.size.width, greaterThan(800));
    });

    test('Contraste WCAG AA >= 4.5:1 em textos e botoes vermelhos sobre vidro solar', () {
      double contrast(Color fg, Color bg) {
        final l1 = fg.computeLuminance();
        final l2 = bg.computeLuminance();
        final hi = l1 > l2 ? l1 : l2;
        final lo = l1 > l2 ? l2 : l1;
        return (hi + 0.05) / (lo + 0.05);
      }

      Color blendOver(Color fg, Color bg) => Color.alphaBlend(fg, bg);

      final dark = ManejoCertoThemeColors.dark();
      for (final phase in SolarPhase.values) {
        final glass = SolarGlassPalette.resolve(
          phase: phase,
          condition: SkyWeatherCondition.clear,
          isDark: true,
        );
        final cardSurface = blendOver(glass.cardBg, const Color(0xFF145CB8));
        expect(contrast(dark.textPrimary, cardSurface), greaterThanOrEqualTo(4.5));
        expect(contrast(dark.textSecondary, cardSurface), greaterThanOrEqualTo(4.5));
        expect(contrast(dark.textMuted, cardSurface), greaterThanOrEqualTo(4.5));
        final dangerSurface = blendOver(dark.dangerBg, cardSurface);
        expect(contrast(dark.dangerText, dangerSurface), greaterThanOrEqualTo(4.5));
      }
      expect(contrast(Colors.white, dark.dangerSolid), greaterThanOrEqualTo(4.5));

      final light = ManejoCertoThemeColors.light();
      for (final phase in [SolarPhase.dawn, SolarPhase.day, SolarPhase.dusk]) {
        final glass = SolarGlassPalette.resolve(
          phase: phase,
          condition: SkyWeatherCondition.clear,
          isDark: false,
        );
        final cardSurface = blendOver(glass.cardBg, const Color(0xFF499CEB));
        expect(contrast(light.textPrimary, cardSurface), greaterThanOrEqualTo(4.5));
        expect(contrast(light.textSecondary, cardSurface), greaterThanOrEqualTo(4.5));
        expect(contrast(light.textMuted, cardSurface), greaterThanOrEqualTo(4.5));
        final dangerSurface = blendOver(light.dangerBg, cardSurface);
        expect(contrast(light.dangerText, dangerSurface), greaterThanOrEqualTo(4.5));
      }
      expect(contrast(Colors.white, light.dangerSolid), greaterThanOrEqualTo(4.5));
    });

    testWidgets('WindCompassDial exibe velocidade, unidade e sem overflow em modo compacto',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(
            body: Center(
              child: WindCompassDial(
                directionDeg: 135,
                cardinal: 'SE',
                speedLabel: '14',
                unitLabel: 'km/h',
                size: 104,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('14'), findsOneWidget);
      expect(find.text('km/h'), findsOneWidget);
    });

    test('MoonPhaseWidget.buildLitPath gera terminador exato em Nova/Quarto/Cheia', () {
      const c = Offset(50, 50);
      const r = 40.0;

      expect(MoonPhaseWidget.buildLitPath(c, r, 0.0).getBounds().isEmpty, isTrue);

      final firstQuarter = MoonPhaseWidget.buildLitPath(c, r, 0.25).getBounds();
      expect(firstQuarter.left, closeTo(50.0, 0.5));
      expect(firstQuarter.right, closeTo(90.0, 0.5));

      final fullMoon = MoonPhaseWidget.buildLitPath(c, r, 0.5).getBounds();
      expect(fullMoon.width, closeTo(80.0, 0.5));

      final lastQuarter = MoonPhaseWidget.buildLitPath(c, r, 0.75).getBounds();
      expect(lastQuarter.left, closeTo(10.0, 0.5));
      expect(lastQuarter.right, closeTo(50.0, 0.5));
    });

    testWidgets('LocationSetupScreen em modo edicao preenche culturas e usa fundo claro no tema claro',
        (tester) async {
      final now = DateTime.now().toUtc();
      final loc = SavedLocationModel(
        id: 'loc-edit',
        accountId: 'u1',
        cep: '29650-000',
        propertyName: 'Sítio Boa Vista',
        city: 'Santa Teresa',
        stateUf: 'ES',
        neighborhood: 'Centro',
        streetOrReference: 'ES-080',
        cropName: 'Café Conilon',
        crops: const ['Café Conilon', 'Cacau'],
        areaHa: 15.5,
        latitude: -19.9352,
        longitude: -40.5988,
        registeredAtUtc: now,
        updatedAtUtc: now,
        isActive: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: LocationSetupScreen(initialLocation: loc),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Editar localização e culturas'), findsOneWidget);
      expect(find.text('Café Conilon'), findsOneWidget);
      expect(find.text('Cacau'), findsOneWidget);
      // Visitante (sem override de auth autenticado) ve CTA "Entrar para salvar".
      expect(find.text('Entrar para salvar'), findsOneWidget);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(AppColors.lightBgPage));
    });

    test('DeviceCompassService suaviza transicao circular 359° <-> 1° sem salto', () {
      final up = DeviceCompassService.smoothHeadingDeg(359, 1, alpha: 0.5);
      expect(up, closeTo(0.0, 0.01));

      final down = DeviceCompassService.smoothHeadingDeg(1, 359, alpha: 0.5);
      expect(down, closeTo(0.0, 0.01));

      expect(DeviceCompassService.cardinalForHeading(0), 'N');
      expect(DeviceCompassService.cardinalForHeading(90), 'L');
      expect(DeviceCompassService.cardinalForHeading(180), 'S');
      expect(DeviceCompassService.cardinalForHeading(270), 'O');
      expect(DeviceCompassService.cardinalForHeading(315), 'NO');
    });

    testWidgets('WindCompassDial suporta modo Ao vivo sem overflow', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Center(
              child: WindCompassDial(
                directionDeg: 90,
                cardinal: 'L',
                speedLabel: '18',
                unitLabel: 'km/h',
                deviceHeadingDeg: 90,
                isLiveHeading: true,
                size: 104,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('18'), findsOneWidget);
      expect(find.text('km/h'), findsOneWidget);
    });
  });
}
