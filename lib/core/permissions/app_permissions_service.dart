import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// Estado simplificado e legivel das permissoes nativas do aparelho.
enum AppPermissionState {
  granted,
  denied,
  permanentlyDenied,
  unavailable;

  bool get isGranted => this == AppPermissionState.granted;

  String get badgeLabel => switch (this) {
        AppPermissionState.granted => 'Ativa no celular',
        AppPermissionState.denied => 'Não ativada',
        AppPermissionState.permanentlyDenied => 'Bloqueada nos ajustes',
        AppPermissionState.unavailable => 'Automática',
      };
}

@immutable
class AppPermissionsSnapshot {
  const AppPermissionsSnapshot({
    this.notifications = AppPermissionState.denied,
    this.location = AppPermissionState.denied,
  });

  final AppPermissionState notifications;
  final AppPermissionState location;
}

/// Servico seguro de leitura e solicitacao de permissoes do celular
/// (Notificacoes e Localizacao GPS em uso), sempre com fallback silencioso
/// em web/desktop/testes para nunca lancar `MissingPluginException`.
class AppPermissionsService {
  const AppPermissionsService();

  bool get _supportsMobilePermissions =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  AppPermissionState _mapStatus(PermissionStatus status) {
    if (status.isGranted || status.isLimited || status.isProvisional) {
      return AppPermissionState.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return AppPermissionState.permanentlyDenied;
    }
    return AppPermissionState.denied;
  }

  Future<AppPermissionsSnapshot> readStatus() async {
    if (!_supportsMobilePermissions) {
      return const AppPermissionsSnapshot(
        notifications: AppPermissionState.unavailable,
        location: AppPermissionState.unavailable,
      );
    }
    try {
      final notif = await Permission.notification.status;
      final loc = await Permission.locationWhenInUse.status;
      return AppPermissionsSnapshot(
        notifications: _mapStatus(notif),
        location: _mapStatus(loc),
      );
    } catch (_) {
      return const AppPermissionsSnapshot(
        notifications: AppPermissionState.unavailable,
        location: AppPermissionState.unavailable,
      );
    }
  }

  Future<AppPermissionState> requestNotifications() async {
    if (!_supportsMobilePermissions) return AppPermissionState.unavailable;
    try {
      final status = await Permission.notification.request();
      return _mapStatus(status);
    } catch (_) {
      return AppPermissionState.unavailable;
    }
  }

  Future<AppPermissionState> requestLocation() async {
    if (!_supportsMobilePermissions) return AppPermissionState.unavailable;
    try {
      final status = await Permission.locationWhenInUse.request();
      return _mapStatus(status);
    } catch (_) {
      return AppPermissionState.unavailable;
    }
  }

  Future<bool> openSystemSettings() async {
    if (!_supportsMobilePermissions) return false;
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }
}

final appPermissionsServiceProvider = Provider<AppPermissionsService>(
  (_) => const AppPermissionsService(),
);
