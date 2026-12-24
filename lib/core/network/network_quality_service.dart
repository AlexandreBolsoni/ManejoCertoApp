import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Motivo pelo qual o Modo Economia / aviso de rede esta ativo
/// (fiel a `NetworkSaverReason` em `ManejoCerto/src/core/network/networkQuality.service.ts`).
enum NetworkSaverReason {
  offline,
  manual,
  slowLatency,
  normal;

  String get label => switch (this) {
        NetworkSaverReason.offline => 'Sem conexão',
        NetworkSaverReason.manual => 'Modo Economia Rural ativo',
        NetworkSaverReason.slowLatency => 'Sinal lento detectado',
        NetworkSaverReason.normal => 'Conexão normal',
      };
}

/// Snapshot imutavel da qualidade de rede observada no dispositivo.
@immutable
class NetworkQualitySnapshot {
  const NetworkQualitySnapshot({
    required this.isOnline,
    required this.transportTypes,
    required this.latencySlowDetected,
    required this.manualRuralDataSaver,
    this.averageLatencyMs,
  });

  final bool isOnline;
  final List<ConnectivityResult> transportTypes;
  final bool latencySlowDetected;
  final bool manualRuralDataSaver;
  final int? averageLatencyMs;

  bool get isDataSaverActive =>
      manualRuralDataSaver || !isOnline || latencySlowDetected;

  NetworkSaverReason get reason {
    if (!isOnline) return NetworkSaverReason.offline;
    if (manualRuralDataSaver) return NetworkSaverReason.manual;
    if (latencySlowDetected) return NetworkSaverReason.slowLatency;
    return NetworkSaverReason.normal;
  }

  /// Rotulo compacto do transporte ativo para exibicao diagnostica.
  String get transportLabel {
    if (!isOnline) return 'Offline';
    if (transportTypes.contains(ConnectivityResult.wifi)) return 'Wi-Fi';
    if (transportTypes.contains(ConnectivityResult.ethernet)) return 'Cabo';
    if (transportTypes.contains(ConnectivityResult.mobile)) return 'Dados móveis';
    if (transportTypes.contains(ConnectivityResult.vpn)) return 'VPN';
    return 'Conectado';
  }
}

/// Servico puro de medicao de latencia e consolidacao do estado de rede rural.
///
/// Reproduz os limiares de `networkQuality.service.ts`:
/// - `slowLatencyMs = 1800`
/// - `fastRecoveryMs = 850`
/// - janela movel de ate 4 amostras (`maxLatencySamples = 4`)
class NetworkLatencyTracker {
  static const int slowLatencyMs = 1800;
  static const int fastRecoveryMs = 850;
  static const int maxLatencySamples = 4;

  final List<int> _samples = [];
  bool _slowDetected = false;

  bool get isSlowDetected => _slowDetected;

  int? get averageLatencyMs {
    if (_samples.isEmpty) return null;
    final sum = _samples.fold<int>(0, (acc, v) => acc + v);
    return (sum / _samples.length).round();
  }

  /// Registra a latencia de uma requisicao HTTP. Retorna `true` se o estado mudou.
  bool record(int durationMs, {bool timedOut = false}) {
    if (durationMs < 0) return false;
    final effective =
        timedOut ? (durationMs < slowLatencyMs + 1000 ? slowLatencyMs + 1000 : durationMs) : durationMs;

    _samples.add(effective);
    if (_samples.length > maxLatencySamples) {
      _samples.removeAt(0);
    }

    final avg = averageLatencyMs ?? effective;
    final previous = _slowDetected;

    if (timedOut || (_samples.length >= 2 && avg >= slowLatencyMs)) {
      _slowDetected = true;
    } else if (durationMs <= fastRecoveryMs && avg < slowLatencyMs * 0.7) {
      _slowDetected = false;
    }

    return previous != _slowDetected;
  }

  /// Limpa historico ao recuperar sinal apos periodo offline.
  bool resetOnReconnect() {
    final hadState = _samples.isNotEmpty || _slowDetected;
    _samples.clear();
    _slowDetected = false;
    return hadState;
  }
}
