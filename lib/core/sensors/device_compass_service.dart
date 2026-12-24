import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Leitura de azimute magnetico do aparelho (`0..360°`, onde `0°` = Norte).
@immutable
class DeviceHeadingReading {
  const DeviceHeadingReading({
    required this.headingDeg,
    required this.accuracy,
    required this.isAvailable,
  });

  final double headingDeg;
  final int accuracy;
  final bool isAvailable;

  /// Android `SensorManager.SENSOR_STATUS_ACCURACY_LOW` = 1.
  bool get needsCalibration => isAvailable && accuracy <= 1;

  static const DeviceHeadingReading unavailable = DeviceHeadingReading(
    headingDeg: 0.0,
    accuracy: 0,
    isAvailable: false,
  );
}

/// Servico leve e 100% offline para orientacao real da bussola do aparelho.
///
/// Usa o `EventChannel('br.app.manejocerto/compass')` alimentado no Android por
/// `TYPE_ROTATION_VECTOR` (fusao acelerometro + magnetometro + giroscopio) com
/// fallback para `TYPE_ACCELEROMETER + TYPE_MAGNETIC_FIELD`, sem exigir
/// permissoes extras. Em plataformas sem canal nativo (web, desktop, testes),
/// emite [DeviceHeadingReading.unavailable] silenciosamente.
class DeviceCompassService {
  const DeviceCompassService();

  static const EventChannel _channel =
      EventChannel('br.app.manejocerto/compass');

  Stream<DeviceHeadingReading> headingStream() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return Stream.value(DeviceHeadingReading.unavailable);
    }

    late final StreamController<DeviceHeadingReading> controller;
    StreamSubscription<dynamic>? sub;

    controller = StreamController<DeviceHeadingReading>(
      onListen: () {
        try {
          sub = _channel.receiveBroadcastStream().listen(
            (raw) {
              if (raw is Map) {
                final available = raw['available'] == true;
                final deg = (raw['headingDeg'] as num?)?.toDouble() ?? 0.0;
                final acc = (raw['accuracy'] as num?)?.toInt() ?? 2;
                controller.add(
                  DeviceHeadingReading(
                    headingDeg: ((deg % 360.0) + 360.0) % 360.0,
                    accuracy: acc,
                    isAvailable: available,
                  ),
                );
              }
            },
            onError: (_) {
              if (!controller.isClosed) {
                controller.add(DeviceHeadingReading.unavailable);
              }
            },
          );
        } on MissingPluginException {
          controller.add(DeviceHeadingReading.unavailable);
        } on PlatformException {
          controller.add(DeviceHeadingReading.unavailable);
        }
      },
      onCancel: () async {
        await sub?.cancel();
        sub = null;
      },
    );

    return controller.stream;
  }

  /// Suavizacao circular (shortest-angle lerp) evitando saltos em `359° <-> 0°`.
  static double smoothHeadingDeg(
    double currentDeg,
    double targetDeg, {
    double alpha = 0.24,
  }) {
    final normCurrent = ((currentDeg % 360.0) + 360.0) % 360.0;
    final normTarget = ((targetDeg % 360.0) + 360.0) % 360.0;
    final delta = ((normTarget - normCurrent + 540.0) % 360.0) - 180.0;
    final next = normCurrent + delta * alpha.clamp(0.05, 1.0);
    return ((next % 360.0) + 360.0) % 360.0;
  }

  /// Converte azimute em graus para rumo cardinal em portugues (`L` / `O`).
  static String cardinalForHeading(double headingDeg) {
    const labels = ['N', 'NE', 'L', 'SE', 'S', 'SO', 'O', 'NO'];
    final normalized = ((headingDeg % 360.0) + 360.0) % 360.0;
    final idx = ((normalized + 22.5) / 45.0).floor() % 8;
    return labels[idx];
  }
}

final deviceCompassServiceProvider = Provider<DeviceCompassService>(
  (_) => const DeviceCompassService(),
);
