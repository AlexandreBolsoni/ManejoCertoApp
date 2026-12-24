import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/device_preferences_repository.dart';
import '../utils/app_logger.dart';
import 'network_quality_service.dart';

/// Notifier Riverpod que monitora `connectivity_plus`, latencia real das chamadas HTTP
/// e o interruptor manual "Modo Economia Rural" persistido no Drift.
class NetworkQualityNotifier extends Notifier<NetworkQualitySnapshot> {
  final Connectivity _connectivity = Connectivity();
  final NetworkLatencyTracker _latencyTracker = NetworkLatencyTracker();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _connectivityEventReceived = false;

  @override
  NetworkQualitySnapshot build() {
    _connectivityEventReceived = false;
    _subscription?.cancel();
    _subscription = _connectivity.onConnectivityChanged.listen(
      _onConnectivityChanged,
      onError: (Object error) {
        AppLogger.warn('NetworkQuality', 'Erro no listener de rede', error: error);
      },
    );

    ref.onDispose(() {
      _subscription?.cancel();
    });

    unawaited(_hydrateInitialState());

    // Fail-safe offline until the first platform check completes so cold-start
    // requests in airplane mode never stall on sockets before cache fallback.
    return const NetworkQualitySnapshot(
      isOnline: false,
      transportTypes: [ConnectivityResult.none],
      latencySlowDetected: false,
      manualRuralDataSaver: false,
    );
  }

  Future<void> _hydrateInitialState() async {
    final prefsRepo = ref.read(devicePreferencesRepositoryProvider);
    final savedManual = await prefsRepo.readManualRuralDataSaver();

    List<ConnectivityResult> results = const [ConnectivityResult.none];
    try {
      results = await _connectivity.checkConnectivity();
    } catch (e) {
      AppLogger.warn('NetworkQuality', 'Falha ao consultar conectividade', error: e);
    }

    if (!ref.mounted) return;
    if (_connectivityEventReceived) {
      // Stream delivered a newer event while hydrating; keep fresh transport state.
      state = NetworkQualitySnapshot(
        isOnline: state.isOnline,
        transportTypes: state.transportTypes,
        latencySlowDetected: state.latencySlowDetected,
        manualRuralDataSaver: savedManual,
        averageLatencyMs: state.averageLatencyMs,
      );
      return;
    }

    final online = _hasAnyTransport(results);
    state = NetworkQualitySnapshot(
      isOnline: online,
      transportTypes: results,
      latencySlowDetected: _latencyTracker.isSlowDetected,
      manualRuralDataSaver: savedManual,
      averageLatencyMs: _latencyTracker.averageLatencyMs,
    );
  }

  /// Re-checks platform connectivity (e.g., on foreground resume after Doze).
  Future<void> refreshConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _onConnectivityChanged(results);
    } catch (e) {
      AppLogger.warn('NetworkQuality', 'Falha ao atualizar conectividade', error: e);
    }
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    if (!ref.mounted) return;
    _connectivityEventReceived = true;
    final wasOnline = state.isOnline;
    final isNowOnline = _hasAnyTransport(results);

    if (!wasOnline && isNowOnline) {
      _latencyTracker.resetOnReconnect();
    }

    state = NetworkQualitySnapshot(
      isOnline: isNowOnline,
      transportTypes: results,
      latencySlowDetected: _latencyTracker.isSlowDetected,
      manualRuralDataSaver: state.manualRuralDataSaver,
      averageLatencyMs: _latencyTracker.averageLatencyMs,
    );
  }

  void recordRequestLatency(int durationMs, {bool timedOut = false}) {
    if (!ref.mounted) return;
    final changed = _latencyTracker.record(durationMs, timedOut: timedOut);
    if (!changed && state.averageLatencyMs == _latencyTracker.averageLatencyMs) {
      return;
    }
    state = NetworkQualitySnapshot(
      isOnline: state.isOnline,
      transportTypes: state.transportTypes,
      latencySlowDetected: _latencyTracker.isSlowDetected,
      manualRuralDataSaver: state.manualRuralDataSaver,
      averageLatencyMs: _latencyTracker.averageLatencyMs,
    );
  }

  Future<void> setManualRuralDataSaver(bool enabled) async {
    state = NetworkQualitySnapshot(
      isOnline: state.isOnline,
      transportTypes: state.transportTypes,
      latencySlowDetected: state.latencySlowDetected,
      manualRuralDataSaver: enabled,
      averageLatencyMs: state.averageLatencyMs,
    );
    await ref
        .read(devicePreferencesRepositoryProvider)
        .saveManualRuralDataSaver(enabled);
  }

  bool _hasAnyTransport(List<ConnectivityResult> results) {
    return results.any((item) => item != ConnectivityResult.none);
  }
}

final networkQualityProvider =
    NotifierProvider<NetworkQualityNotifier, NetworkQualitySnapshot>(
  NetworkQualityNotifier.new,
);
