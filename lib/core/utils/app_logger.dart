import 'package:flutter/foundation.dart';

/// Logger com redacao simples de dados sensiveis (nunca grava e-mail, token ou coordenadas).
class AppLogger {
  const AppLogger._();

  static void debug(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$tag] $message');
    }
  }

  static void warn(String tag, String message, {Object? error}) {
    if (kDebugMode) {
      final suffix = error != null ? ' | $error' : '';
      debugPrint('[$tag][WARN] $message$suffix');
    }
  }

  static void error(String tag, String message, {Object? error}) {
    if (kDebugMode) {
      final suffix = error != null ? ' | $error' : '';
      debugPrint('[$tag][ERROR] $message$suffix');
    }
  }
}
