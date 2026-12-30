import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'core/background/background_sync_service.dart';
import 'core/config/app_env.dart';
import 'core/utils/app_logger.dart';
import 'shared/widgets/volumetric_sky_layer.dart';

/// Inicializacao base do app nativo, tema pt-BR, widgets de tela inicial e
/// sincronizacao periodica em background (`workmanager` + `home_widget`).
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final skyReady = SkySceneAssets.load();
  await initializeDateFormatting('pt_BR');

  if (!AppEnv.isFirebaseConfigured) {
    AppLogger.debug(
      'Bootstrap',
      'Firebase ainda nao configurado neste ambiente (executando em modo local/offline).',
    );
  }

  unawaited(BackgroundSyncScheduler.initializeAndSchedule());

  // Espera o ceu antes do primeiro quadro para nao mostrar o antigo e trocar.
  // Se demorar, o app abre assim mesmo e o ceu novo entra quando estiver pronto.
  await skyReady.timeout(
    const Duration(milliseconds: 1500),
    onTimeout: () => null,
  );

  runApp(
    const ProviderScope(
      child: ManejoCertoApp(),
    ),
  );
}
