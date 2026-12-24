import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'device_platform_stub.dart'
    if (dart.library.io) 'device_platform_io.dart';

/// Leitura normalizada (`-1.0..1.0`) da inclinacao fisica do aparelho para
/// parallax atmosferico suave (OS-2.7).
@immutable
class DeviceTiltReading {
  const DeviceTiltReading({
    required this.available,
    required this.dx,
    required this.dy,
  });

  final bool available;
  final double dx;
  final double dy;

  Offset get offset => Offset(dx.clamp(-1.0, 1.0), dy.clamp(-1.0, 1.0));

  static const DeviceTiltReading unavailable = DeviceTiltReading(
    available: false,
    dx: 0.0,
    dy: 0.0,
  );
}

/// Servico seguro e opcional de inclinacao via `EventChannel('br.app.manejocerto/tilt')`.
///
/// - Nunca exige permissoes extras nem quebra em iOS, Web ou testes unitarios.
/// - Aplica filtro passa-baixa e clamping rigoroso (`-1..1`) para impedir enjoo visual.
class DeviceTiltService {
  DeviceTiltService({
    EventChannel? channel,
    this.isAndroidOverride,
  }) : _channel = channel ?? const EventChannel('br.app.manejocerto/tilt');

  final EventChannel _channel;
  final bool? isAndroidOverride;

  bool get isPlatformSupported {
    final override = isAndroidOverride;
    if (override != null) return override;
    if (kIsWeb) return false;
    return isAndroidNativeRuntime;
  }

  /// Suaviza o deslocamento anterior -> alvo e ignora micro-oscilacoes (anti-tremor).
  static Offset smoothOffset(
    Offset current,
    Offset target, {
    double factor = 0.22,
    double deadzone = 0.008,
  }) {
    final clampedTarget = Offset(
      target.dx.clamp(-1.0, 1.0),
      target.dy.clamp(-1.0, 1.0),
    );
    if ((clampedTarget - current).distance < deadzone) {
      return current;
    }
    return Offset(
      current.dx + (clampedTarget.dx - current.dx) * factor,
      current.dy + (clampedTarget.dy - current.dy) * factor,
    );
  }

  Stream<DeviceTiltReading> watchTilt() {
    if (!isPlatformSupported) {
      return Stream<DeviceTiltReading>.value(DeviceTiltReading.unavailable);
    }
    try {
      return _channel.receiveBroadcastStream().map(_parseEvent).handleError(
        (Object _) => DeviceTiltReading.unavailable,
      );
    } on MissingPluginException {
      return Stream<DeviceTiltReading>.value(DeviceTiltReading.unavailable);
    } on PlatformException {
      return Stream<DeviceTiltReading>.value(DeviceTiltReading.unavailable);
    }
  }

  static DeviceTiltReading _parseEvent(dynamic event) {
    if (event is! Map) return DeviceTiltReading.unavailable;
    final available = event['available'] == true;
    if (!available) return DeviceTiltReading.unavailable;
    final rawDx = event['dx'];
    final rawDy = event['dy'];
    final dx = rawDx is num ? rawDx.toDouble().clamp(-1.0, 1.0) : 0.0;
    final dy = rawDy is num ? rawDy.toDouble().clamp(-1.0, 1.0) : 0.0;
    return DeviceTiltReading(available: true, dx: dx, dy: dy);
  }
}
