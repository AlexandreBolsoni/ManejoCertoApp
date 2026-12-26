import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Diagnostico real do sistema operacional sobre o que esta limitando animacoes.
@immutable
class SystemAnimationDiagnostics {
  const SystemAnimationDiagnostics({
    this.isAvailable = false,
    this.isPowerSaveMode = false,
    this.animatorDurationScale = 1.0,
    this.transitionAnimationScale = 1.0,
    this.windowAnimationScale = 1.0,
    this.manufacturer = '',
  });

  final bool isAvailable;
  final bool isPowerSaveMode;
  final double animatorDurationScale;
  final double transitionAnimationScale;
  final double windowAnimationScale;
  final String manufacturer;

  bool get isAnimatorDisabled => animatorDurationScale <= 0.001;
  bool get isTransitionOrWindowDisabled =>
      transitionAnimationScale <= 0.001 || windowAnimationScale <= 0.001;

  bool get isXiaomiLike {
    final m = manufacturer.toLowerCase();
    return m.contains('xiaomi') || m.contains('redmi') || m.contains('poco');
  }

  /// Alvo recomendado de configuracao do Android para abrir com 1 toque.
  String get recommendedSettingsTarget {
    if (isPowerSaveMode) return 'battery';
    if (isAnimatorDisabled || isTransitionOrWindowDisabled) return 'developer';
    return 'accessibility';
  }

  String get recommendedSettingsButtonLabel {
    if (isPowerSaveMode) return 'Abrir Economia de bateria';
    if (isAnimatorDisabled || isTransitionOrWindowDisabled) {
      return 'Abrir Opções do desenvolvedor';
    }
    return 'Abrir Acessibilidade';
  }

  /// Lista legivel de motivos reais detectados no aparelho.
  List<String> detectedReasons({required bool mediaQueryDisableAnimations}) {
    final reasons = <String>[];
    if (isPowerSaveMode) {
      reasons.add(
        'Economia de bateria do celular está ligada (pausa animações do sistema automaticamente).',
      );
    }
    if (isAnimatorDisabled) {
      reasons.add(
        'Escala de duração do Animator está em 0× (Desligada) nas Opções do desenvolvedor ou em Acessibilidade → Remover animações.',
      );
    } else if (isTransitionOrWindowDisabled) {
      reasons.add(
        'Animações de janela ou transição estão desligadas nas configurações do sistema.',
      );
    }
    if (reasons.isEmpty && mediaQueryDisableAnimations) {
      reasons.add(
        isXiaomiLike
            ? 'O sistema MIUI/HyperOS sinalizou redução de movimento ativa (pode vir do modo de desempenho/economia ou de Acessibilidade → Visão → Remover animações).'
            : 'O sistema operacional sinalizou redução de movimento ativa nas configurações de Acessibilidade ou Bateria.',
      );
    }
    return reasons;
  }

  String helpSteps({required bool mediaQueryDisableAnimations}) {
    final lines = <String>[
      'O que encontramos no seu celular:',
      for (final r in detectedReasons(
        mediaQueryDisableAnimations: mediaQueryDisableAnimations,
      ))
        '• $r',
      '',
      'Como liberar nas configurações do Android:',
      if (isPowerSaveMode)
        '1. Desative a Economia de bateria (Configurações → Bateria).',
      if (isAnimatorDisabled || isTransitionOrWindowDisabled)
        '1. Em Configurações → Opções do desenvolvedor, mude "Escala de duração do Animator" de Desligada para 1×.',
      '• Em Configurações → Acessibilidade → Visão, verifique se "Remover animações" está desligado.',
      if (isXiaomiLike)
        '• Em Xiaomi/Redmi/POCO: confira também em Configurações → Bateria se o modo de economia não está ligado.',
      '',
      'Se preferir manter a economia do celular e liberar só aqui no Manejo Certo, basta ligar a opção "Forçar animações neste app" logo abaixo.',
    ];
    return lines.join('\n');
  }
}

class SystemAnimationDiagnosticsService {
  const SystemAnimationDiagnosticsService();

  static const MethodChannel _channel =
      MethodChannel('br.app.manejocerto/system_diagnostics');

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<SystemAnimationDiagnostics> read() async {
    if (!_isAndroid) return const SystemAnimationDiagnostics();
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getAnimationDiagnostics',
      );
      if (raw == null) return const SystemAnimationDiagnostics();
      return SystemAnimationDiagnostics(
        isAvailable: true,
        isPowerSaveMode: raw['isPowerSaveMode'] == true,
        animatorDurationScale:
            (raw['animatorDurationScale'] as num?)?.toDouble() ?? 1.0,
        transitionAnimationScale:
            (raw['transitionAnimationScale'] as num?)?.toDouble() ?? 1.0,
        windowAnimationScale:
            (raw['windowAnimationScale'] as num?)?.toDouble() ?? 1.0,
        manufacturer: (raw['manufacturer'] ?? '').toString(),
      );
    } catch (_) {
      return const SystemAnimationDiagnostics();
    }
  }

  Future<bool> openSystemSettings(String target) async {
    if (!_isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'openSystemSettings',
        {'target': target},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}

final systemAnimationDiagnosticsServiceProvider =
    Provider<SystemAnimationDiagnosticsService>(
  (_) => const SystemAnimationDiagnosticsService(),
);
