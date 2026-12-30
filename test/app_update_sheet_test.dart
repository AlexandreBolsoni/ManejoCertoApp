import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/core/update/app_update_service.dart';
import 'package:manejo_certo/shared/widgets/app_button.dart';
import 'package:manejo_certo/shared/widgets/app_update_sheet.dart';

/// Preencha com --dart-define=MC_CAPTURE_DIR=pasta para salvar as imagens.
const _captureDir = String.fromEnvironment('MC_CAPTURE_DIR');

class _FixedController extends AppUpdateController {
  _FixedController(this.initial);

  final AppUpdateState initial;

  @override
  AppUpdateState build() => initial;
}

const _release = AppReleaseInfo(
  tagName: '2.24.6',
  version: '2.24.6',
  apkDownloadUrl:
      'https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/download/2.24.6/ManejoCerto-Android.apk',
  releasePageUrl:
      'https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/tag/2.24.6',
  releaseNotes: 'Previsão do topo igual à das próximas horas.',
  apkSizeBytes: 75000000,
);

AppUpdateState _state(
  AppUpdateStage stage, {
  double progress = 0,
  String? status,
  String? error,
}) =>
    AppUpdateState(
      installedVersion: '2.24.5',
      stage: stage,
      availableRelease: _release,
      downloadProgress: progress,
      statusMessage: status,
      errorMessage: error,
    );

void main() {
  setUpAll(() async {
    if (_captureDir.isEmpty) return;
    for (final (family, file) in [
      ('DM Sans', 'DMSans-Variable.ttf'),
      ('Manrope', 'Manrope-Variable.ttf'),
    ]) {
      final loader = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/$file'));
      await loader.load();
    }
  });

  Future<void> pump(
    WidgetTester tester,
    AppUpdateState state, {
    bool dark = true,
    Widget child = const AppUpdateSheet(),
    String? capture,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          appUpdateControllerProvider.overrideWith(
            () => _FixedController(state),
          ),
        ],
        child: RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            home: MediaQuery.withClampedTextScaling(
              minScaleFactor: textScale,
              maxScaleFactor: textScale,
              child: Scaffold(
                body: Align(alignment: Alignment.bottomCenter, child: child),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    if (_captureDir.isEmpty || capture == null) return;
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_captureDir/$capture.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('versao nova: uma acao, novidades recolhidas e sem link externo',
      (tester) async {
    await pump(tester, _state(AppUpdateStage.updateAvailable));
    expect(find.text('Nova versão disponível'), findsOneWidget);
    expect(find.text('Da 2.24.5 para a 2.24.6 · 71,5 MB'), findsOneWidget);
    expect(find.byType(AppButton), findsOneWidget);
    expect(find.text('Baixar pelo site'), findsNothing);
    expect(find.text(_release.releaseNotes), findsNothing);

    await tester.tap(find.text('Novidades'));
    await tester.pump();
    expect(find.text(_release.releaseNotes), findsOneWidget);
  });

  testWidgets('download mostra progresso e permite cancelar', (tester) async {
    await pump(tester, _state(AppUpdateStage.downloading, progress: 0.42));
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('Continuar usando o app'), findsOneWidget);
    expect(find.text('Cancelar download'), findsOneWidget);

    await pump(tester, _state(AppUpdateStage.verifying));
    expect(find.text('Cancelar download'), findsNothing);
  });

  testWidgets('erro explica, deixa repetir e oferece o site', (tester) async {
    await pump(
      tester,
      _state(AppUpdateStage.error, error: 'Falha ao baixar.'),
    );
    expect(find.text('Falha ao baixar.'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(find.text('Baixar pelo site'), findsOneWidget);
  });

  testWidgets('estados cabem na tela estreita com letra grande',
      (tester) async {
    for (final stage in AppUpdateStage.values) {
      final state = _state(
        stage,
        progress: 0.42,
        error: stage == AppUpdateStage.error
            ? 'Falha ao baixar a atualização. Verifique sua internet e tente novamente.'
            : null,
      );
      await pump(tester, state, textScale: 1.6);
      expect(tester.takeException(), isNull, reason: 'folha: $stage');
      await pump(
        tester,
        state,
        textScale: 1.6,
        child: const AppUpdateHubCard(),
      );
      expect(tester.takeException(), isNull, reason: 'cartao: $stage');
    }
  });

  testWidgets('capturas para revisao visual', (tester) async {
    for (final dark in [true, false]) {
      final t = dark ? 'escuro' : 'claro';
      final cases = {
        'nova': _state(AppUpdateStage.updateAvailable),
        'permissao': _state(AppUpdateStage.needsInstallPermission),
        'baixando': _state(AppUpdateStage.downloading, progress: 0.42),
        'pronta': _state(
          AppUpdateStage.readyToInstall,
          status: 'Confirme "Atualizar" na janela do Android.',
        ),
        'erro': _state(
          AppUpdateStage.error,
          error:
              'Falha ao baixar a atualização. Verifique sua internet e tente novamente.',
        ),
      };
      for (final e in cases.entries) {
        await pump(tester, e.value, dark: dark, capture: '$t-${e.key}');
      }
      await pump(
        tester,
        _state(AppUpdateStage.updateAvailable),
        dark: dark,
        capture: '$t-cartoes',
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppUpdateAvailableBanner(),
            AppUpdateHubCard(),
          ],
        ),
      );
    }
  }, skip: _captureDir.isEmpty);
}
