/// Strict allowlist parser and builder for Home Screen Widget deep links.
///
/// Rejects arbitrary schemes, foreign hosts, path traversal, and unknown routes.
class WidgetDeepLink {
  const WidgetDeepLink._();

  static const String scheme = 'manejocerto';
  static const String host = 'widget';

  static final Uri refreshUri = Uri(
    scheme: scheme,
    host: host,
    path: '/refresh',
  );

  static final Uri alertsUri = Uri(
    scheme: scheme,
    host: host,
    path: '/alertas',
  );

  static final Uri radarUri = Uri(
    scheme: scheme,
    host: host,
    path: '/radar',
  );

  static final Uri marketUri = Uri(
    scheme: scheme,
    host: host,
    path: '/mercado',
  );

  static final RegExp _safeLocationId = RegExp(r'^[a-zA-Z0-9_-]{1,64}$');

  static Uri todayUri({String? locationId}) {
    final trimmed = locationId?.trim() ?? '';
    final isSafe = trimmed.isNotEmpty && _safeLocationId.hasMatch(trimmed);
    return Uri(
      scheme: scheme,
      host: host,
      path: '/hoje',
      queryParameters: isSafe ? {'location': trimmed} : null,
    );
  }

  static bool isRefreshUri(Uri? uri) {
    if (uri == null) return false;
    return uri.scheme.toLowerCase() == scheme &&
        uri.host.toLowerCase() == host &&
        uri.path == '/refresh';
  }

  /// Resolves a widget URI to an internal GoRouter location, or `null` if invalid.
  static String? resolveRoute(Uri? uri) {
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != scheme) return null;
    if (uri.host.toLowerCase() != host) return null;
    if (uri.hasFragment || uri.path.contains('..')) return null;

    return switch (uri.path) {
      '/hoje' => _resolveToday(uri),
      '/alertas' => '/alertas',
      '/radar' => '/radar',
      '/mercado' => '/mercado',
      _ => null,
    };
  }

  static String _resolveToday(Uri uri) {
    final rawLocation = uri.queryParameters['location']?.trim() ?? '';
    if (rawLocation.isNotEmpty && _safeLocationId.hasMatch(rawLocation)) {
      return '/hoje?location=$rawLocation';
    }
    return '/hoje';
  }
}
