import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../utils/app_logger.dart';

/// Informacoes de uma release oficial encontrada no GitHub Releases.
@immutable
class AppReleaseInfo {
  const AppReleaseInfo({
    required this.tagName,
    required this.version,
    required this.apkDownloadUrl,
    required this.releasePageUrl,
    required this.releaseNotes,
    this.apkSizeBytes = 0,
    this.sha256DownloadUrl,
  });

  final String tagName;
  final String version;
  final String apkDownloadUrl;
  final String releasePageUrl;
  final String releaseNotes;
  final int apkSizeBytes;
  final String? sha256DownloadUrl;

  String get sizeLabel {
    if (apkSizeBytes <= 0) return '';
    final mb = apkSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }
}

enum AppUpdateStage {
  idle,
  checking,
  upToDate,
  updateAvailable,
  needsInstallPermission,
  downloading,
  verifying,
  readyToInstall,
  installing,
  error,
}

enum ApkInstallResult { launched, untrusted, failed }

@immutable
class AppUpdateState {
  const AppUpdateState({
    this.installedVersion = AppUpdateService.fallbackVersionName,
    this.installedBuild = AppUpdateService.fallbackVersionCode,
    this.stage = AppUpdateStage.idle,
    this.availableRelease,
    this.downloadProgress = 0,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.statusMessage,
    this.errorMessage,
    this.dismissedBanner = false,
    this.isMinimized = false,
  });

  final String installedVersion;
  final int installedBuild;
  final AppUpdateStage stage;
  final AppReleaseInfo? availableRelease;
  final double downloadProgress;
  final int downloadedBytes;
  final int totalBytes;
  final String? statusMessage;
  final String? errorMessage;
  final bool dismissedBanner;
  final bool isMinimized;

  bool get hasUpdate =>
      availableRelease != null &&
      (stage == AppUpdateStage.updateAvailable ||
          stage == AppUpdateStage.needsInstallPermission ||
          stage == AppUpdateStage.downloading ||
          stage == AppUpdateStage.verifying ||
          stage == AppUpdateStage.readyToInstall ||
          stage == AppUpdateStage.installing);

  bool get isBusy =>
      stage == AppUpdateStage.checking ||
      stage == AppUpdateStage.downloading ||
      stage == AppUpdateStage.verifying ||
      stage == AppUpdateStage.installing;

  bool get showFloatingPill =>
      isMinimized &&
      availableRelease != null &&
      (stage == AppUpdateStage.downloading ||
          stage == AppUpdateStage.verifying ||
          stage == AppUpdateStage.readyToInstall);

  AppUpdateState copyWith({
    String? installedVersion,
    int? installedBuild,
    AppUpdateStage? stage,
    AppReleaseInfo? availableRelease,
    bool clearRelease = false,
    double? downloadProgress,
    int? downloadedBytes,
    int? totalBytes,
    String? statusMessage,
    bool clearStatus = false,
    String? errorMessage,
    bool clearError = false,
    bool? dismissedBanner,
    bool? isMinimized,
  }) {
    return AppUpdateState(
      installedVersion: installedVersion ?? this.installedVersion,
      installedBuild: installedBuild ?? this.installedBuild,
      stage: stage ?? this.stage,
      availableRelease:
          clearRelease ? null : (availableRelease ?? this.availableRelease),
      downloadProgress: downloadProgress ?? this.downloadProgress,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      dismissedBanner: dismissedBanner ?? this.dismissedBanner,
      isMinimized: isMinimized ?? this.isMinimized,
    );
  }
}

/// Servico de autoatualizacao Android via GitHub Releases oficial
/// (`AlexandreBolsoni/ManejoCertoApp`), com allowlist de dominio. Antes de abrir
/// o instalador, o lado nativo confere pacote, assinatura e versao do APK. O
/// SHA-256, quando publicado, tambem precisa bater.
class AppUpdateService {
  AppUpdateService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                headers: const {
                  'Accept': 'application/vnd.github+json',
                  'User-Agent': 'ManejoCertoApp-Updater',
                },
              ),
            );

  static const String repoOwner = 'AlexandreBolsoni';
  static const String repoName = 'ManejoCertoApp';
  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';
  static const String releasesListApiUrl =
      'https://api.github.com/repos/$repoOwner/$repoName/releases?per_page=12';
  static const String releasesWebUrl =
      'https://github.com/$repoOwner/$repoName/releases';
  static const String allowedDownloadPrefix =
      'https://github.com/$repoOwner/$repoName/releases/download/';
  static const String apkAssetName = 'ManejoCerto-Android.apk';
  static const String sha256AssetName = 'ManejoCerto-Android.apk.sha256';

  static const String fallbackVersionName = '3.0.1';
  static const int fallbackVersionCode = 234;

  static const MethodChannel _channel =
      MethodChannel('br.app.manejocerto/app_update');

  final Dio _dio;

  bool get isAndroidNative =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Compara duas versoes semanticas (`2.22.0` vs `v2.23.0`).
  /// Retorna >0 se [candidate] for mais nova que [current].
  static int compareVersions(String candidate, String current) {
    List<int> parse(String raw) {
      final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first.split('-').first;
      final parts = cleaned.split('.');
      return List<int>.generate(
        3,
        (i) => i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
      );
    }

    final a = parse(candidate);
    final b = parse(current);
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return 0;
  }

  /// Allowlist estrita de seguranca: aceita APENAS URLs oficiais do GitHub Releases deste repo.
  static bool isAllowedDownloadUrl(String url) {
    // O `Uri` resolve `..`, entao o prefixo e conferido no endereco final.
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        uri.toString().startsWith(allowedDownloadPrefix) &&
        !uri.path.toLowerCase().contains('%2e') &&
        !uri.path.toLowerCase().contains('%2f');
  }

  static String? extractSha256Hex(String raw) {
    final match = RegExp(r'\b([a-fA-F0-9]{64})\b').firstMatch(raw);
    return match?.group(1)?.toLowerCase();
  }

  Future<({String versionName, int versionCode})> readInstalledVersion() async {
    if (!isAndroidNative) {
      return (
        versionName: fallbackVersionName,
        versionCode: fallbackVersionCode,
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getInstalledVersion',
      );
      final name = (raw?['versionName'] ?? '').toString().trim();
      final code = (raw?['versionCode'] is num)
          ? (raw!['versionCode'] as num).toInt()
          : fallbackVersionCode;
      return (
        versionName: name.isNotEmpty ? name : fallbackVersionName,
        versionCode: code,
      );
    } catch (_) {
      return (
        versionName: fallbackVersionName,
        versionCode: fallbackVersionCode,
      );
    }
  }

  Future<bool> canRequestPackageInstalls() async {
    if (!isAndroidNative) return false;
    try {
      final allowed =
          await _channel.invokeMethod<bool>('canRequestPackageInstalls');
      return allowed ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openInstallPermissionSettings() async {
    if (!isAndroidNative) return;
    try {
      await _channel.invokeMethod<bool>('openInstallPermissionSettings');
    } catch (e) {
      AppLogger.warn('AppUpdate', 'Falha ao abrir ajustes de instalacao.', error: e);
    }
  }

  Future<bool> verifySha256({
    required String filePath,
    required String expectedHex,
  }) async {
    if (!isAndroidNative) return true;
    try {
      final ok = await _channel.invokeMethod<bool>('verifySha256', {
        'filePath': filePath,
        'expectedSha256': expectedHex.trim().toLowerCase(),
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<ApkInstallResult> triggerNativeInstall(String filePath) async {
    if (!isAndroidNative) return ApkInstallResult.failed;
    try {
      final ok = await _channel.invokeMethod<bool>('installApk', {
        'filePath': filePath,
      });
      return ok == true ? ApkInstallResult.launched : ApkInstallResult.failed;
    } catch (e) {
      AppLogger.warn('AppUpdate', 'Falha ao iniciar instalador nativo.', error: e);
      return e is PlatformException && e.code == 'UNTRUSTED_APK'
          ? ApkInstallResult.untrusted
          : ApkInstallResult.failed;
    }
  }

  /// Consulta a API publica do GitHub Releases e seleciona SEMPRE a maior
  /// versao semantica publicada que tenha APK anexado (evitando depender apenas
  /// de `/releases/latest` em cache ou marcado em versao intermediaria, o que
  /// garante salto direto ex.: `2.22.x`/`2.23.0` -> `2.24.4`).
  Future<AppReleaseInfo?> fetchLatestRelease() async {
    const noCacheHeaders = {'Cache-Control': 'no-cache'};
    final candidates = <AppReleaseInfo>[];

    try {
      final listRes = await _dio.get<dynamic>(
        releasesListApiUrl,
        options: Options(headers: noCacheHeaders),
      );
      if (listRes.data is List) {
        for (final raw in listRes.data as List) {
          final parsed = parseReleaseJson(raw);
          if (parsed != null) candidates.add(parsed);
        }
      }
    } catch (_) {
      // Fallback para /releases/latest abaixo
    }

    if (candidates.isNotEmpty) {
      candidates.sort((a, b) => compareVersions(b.version, a.version));
      return candidates.first;
    }

    final res = await _dio.get<dynamic>(
      latestReleaseApiUrl,
      options: Options(headers: noCacheHeaders),
    );
    return parseReleaseJson(res.data);
  }

  /// Faz o parsing seguro de um objeto JSON de Release do GitHub.
  static AppReleaseInfo? parseReleaseJson(Object? data) {
    if (data is! Map<String, dynamic>) return null;
    if (data['draft'] == true || data['prerelease'] == true) return null;

    final tagName = (data['tag_name'] ?? '').toString().trim();
    if (tagName.isEmpty) return null;
    final cleanVersion = tagName.replaceFirst(RegExp(r'^[vV]'), '');
    final releasePage = (data['html_url'] ?? releasesWebUrl).toString().trim();
    final notes = (data['body'] ?? '').toString().trim();

    final assets = data['assets'];
    String? apkUrl;
    int apkSize = 0;
    String? shaUrl;
    if (assets is List) {
      for (final item in assets.whereType<Map<String, dynamic>>()) {
        final name = (item['name'] ?? '').toString().trim();
        final url = (item['browser_download_url'] ?? '').toString().trim();
        if (name == apkAssetName ||
            (apkUrl == null && name.toLowerCase().endsWith('.apk'))) {
          if (isAllowedDownloadUrl(url)) {
            apkUrl = url;
            apkSize = (item['size'] is num) ? (item['size'] as num).toInt() : 0;
          }
        } else if (name == sha256AssetName ||
            name.toLowerCase().endsWith('.sha256')) {
          if (isAllowedDownloadUrl(url)) {
            shaUrl = url;
          }
        }
      }
    }

    if (apkUrl == null || !isAllowedDownloadUrl(apkUrl)) return null;

    return AppReleaseInfo(
      tagName: tagName,
      version: cleanVersion,
      apkDownloadUrl: apkUrl,
      releasePageUrl: releasePage.startsWith('https://github.com/$repoOwner/$repoName')
          ? releasePage
          : releasesWebUrl,
      releaseNotes: notes,
      apkSizeBytes: apkSize,
      sha256DownloadUrl: shaUrl,
    );
  }

  Future<String?> fetchExpectedSha256(String shaUrl) async {
    if (!isAllowedDownloadUrl(shaUrl)) return null;
    try {
      final res = await _dio.get<String>(
        shaUrl,
        options: Options(responseType: ResponseType.plain),
      );
      if (res.data == null) return null;
      return extractSha256Hex(res.data!);
    } catch (_) {
      return null;
    }
  }

  Future<String> downloadApk({
    required AppReleaseInfo release,
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
  }) async {
    if (!isAllowedDownloadUrl(release.apkDownloadUrl)) {
      throw StateError('URL de download fora do repositório oficial.');
    }
    final tempDir = await getTemporaryDirectory();
    final updatesDir = Directory('${tempDir.path}${Platform.pathSeparator}apk_updates');
    if (!updatesDir.existsSync()) {
      updatesDir.createSync(recursive: true);
    } else {
      // Limpa APKs antigos antes de baixar o novo
      for (final entity in updatesDir.listSync()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
          try {
            entity.deleteSync();
          } catch (_) {}
        }
      }
    }

    final safeVer = release.version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final targetPath =
        '${updatesDir.path}${Platform.pathSeparator}ManejoCerto-$safeVer.apk';

    await _dio.download(
      release.apkDownloadUrl,
      targetPath,
      cancelToken: cancelToken,
      deleteOnError: true,
      options: Options(
        receiveTimeout: const Duration(minutes: 5),
        followRedirects: true,
        maxRedirects: 5,
      ),
      onReceiveProgress: onProgress,
    );
    return targetPath;
  }
}

class AppUpdateController extends Notifier<AppUpdateState> {
  CancelToken? _downloadCancel;
  DateTime? _lastAutoCheckUtc;
  String? _downloadedApkPath;

  static const String _untrustedMessage =
      'O arquivo baixado não passou na verificação de segurança e foi apagado.';

  AppUpdateService get _service => ref.read(appUpdateServiceProvider);

  @override
  AppUpdateState build() {
    ref.onDispose(() {
      _downloadCancel?.cancel();
    });
    unawaited(_loadInstalledVersion());
    return const AppUpdateState();
  }

  Future<void> _loadInstalledVersion() async {
    final info = await _service.readInstalledVersion();
    if (!ref.mounted) return;
    state = state.copyWith(
      installedVersion: info.versionName,
      installedBuild: info.versionCode,
    );
  }

  /// Verificacao automatica silenciosa (no maximo 1 vez a cada 6 horas).
  Future<void> checkSilentlyIfDue() async {
    if (!_service.isAndroidNative) return;
    final now = DateTime.now().toUtc();
    if (_lastAutoCheckUtc != null &&
        now.difference(_lastAutoCheckUtc!) < const Duration(hours: 6)) {
      return;
    }
    _lastAutoCheckUtc = now;
    await checkForUpdates(silent: true);
  }

  Future<void> checkForUpdates({bool silent = false}) async {
    if (state.isBusy) return;
    final installed = await _service.readInstalledVersion();
    if (!ref.mounted) return;

    if (!silent) {
      state = state.copyWith(
        installedVersion: installed.versionName,
        installedBuild: installed.versionCode,
        stage: AppUpdateStage.checking,
        statusMessage: 'Procurando atualização...',
        clearError: true,
      );
    } else {
      state = state.copyWith(
        installedVersion: installed.versionName,
        installedBuild: installed.versionCode,
      );
    }

    try {
      final latest = await _service.fetchLatestRelease();
      if (!ref.mounted) return;
      if (latest == null) {
        if (!silent) {
          state = state.copyWith(
            stage: AppUpdateStage.upToDate,
            statusMessage: 'Nenhuma atualização pendente no momento.',
            clearError: true,
          );
        }
        return;
      }

      final cmp = AppUpdateService.compareVersions(
        latest.version,
        installed.versionName,
      );
      if (cmp > 0) {
        state = state.copyWith(
          stage: AppUpdateStage.updateAvailable,
          availableRelease: latest,
          clearStatus: true,
          dismissedBanner: false,
          clearError: true,
        );
      } else {
        state = state.copyWith(
          stage: AppUpdateStage.upToDate,
          clearRelease: true,
          statusMessage: 'Você já usa a versão mais recente.',
          clearError: true,
        );
      }
    } catch (_) {
      if (!ref.mounted) return;
      if (!silent) {
        state = state.copyWith(
          stage: AppUpdateStage.error,
          errorMessage:
              'Não foi possível verificar atualizações agora. Confira sua conexão e tente novamente.',
        );
      }
    }
  }

  Future<void> startDownloadAndInstall() async {
    final release = state.availableRelease;
    if (release == null || state.isBusy) return;

    // 1. Verifica permissao Android "Instalar apps desconhecidos" com explicacao antes
    if (_service.isAndroidNative) {
      final canInstall = await _service.canRequestPackageInstalls();
      if (!ref.mounted) return;
      if (!canInstall) {
        state = state.copyWith(
          stage: AppUpdateStage.needsInstallPermission,
          statusMessage:
              'Autorize "Instalar apps desconhecidos" para o Manejo Certo uma única vez para instalar direto pelo app.',
          clearError: true,
        );
        return;
      }
    }

    // Se ja baixou esse APK na sessao, dispara instalacao direto
    if (_downloadedApkPath != null && File(_downloadedApkPath!).existsSync()) {
      await _launchInstaller(_downloadedApkPath!);
      return;
    }

    _downloadCancel?.cancel();
    _downloadCancel = CancelToken();

    state = state.copyWith(
      stage: AppUpdateStage.downloading,
      downloadProgress: 0,
      downloadedBytes: 0,
      totalBytes: release.apkSizeBytes,
      statusMessage: 'Baixando Manejo Certo ${release.tagName}...',
      clearError: true,
    );

    try {
      final filePath = await _service.downloadApk(
        release: release,
        cancelToken: _downloadCancel,
        onProgress: (received, total) {
          if (!ref.mounted) return;
          final effectiveTotal = total > 0 ? total : release.apkSizeBytes;
          final progress = effectiveTotal > 0
              ? (received / effectiveTotal).clamp(0.0, 1.0)
              : 0.0;
          state = state.copyWith(
            downloadProgress: progress,
            downloadedBytes: received,
            totalBytes: effectiveTotal,
          );
        },
      );
      if (!ref.mounted) return;

      // 2. Valida integridade SHA-256 se o release publicou o arquivo .sha256
      if (release.sha256DownloadUrl != null) {
        state = state.copyWith(
          stage: AppUpdateStage.verifying,
          downloadProgress: 1.0,
          statusMessage: 'Verificando integridade do arquivo (SHA-256)...',
        );
        final expected =
            await _service.fetchExpectedSha256(release.sha256DownloadUrl!);
        final valid = expected != null &&
            await _service.verifySha256(
              filePath: filePath,
              expectedHex: expected,
            );
        if (!ref.mounted) return;
        if (!valid) {
          try {
            File(filePath).deleteSync();
          } catch (_) {}
          state = state.copyWith(
            stage: AppUpdateStage.error,
            isMinimized: false,
            errorMessage: expected == null
                ? 'Não foi possível conferir a segurança do arquivo. Tente de novo.'
                : _untrustedMessage,
          );
          return;
        }
      }

      _downloadedApkPath = filePath;
      if (state.isMinimized) {
        // Usuario minimizou o pop-up para continuar usando o app: avisa na
        // pilula flutuante sem interromper a tela atual; 1 toque instala.
        state = state.copyWith(
          stage: AppUpdateStage.readyToInstall,
          downloadProgress: 1.0,
          clearStatus: true,
          clearError: true,
        );
      } else {
        await _launchInstaller(filePath);
      }
    } on DioException catch (e) {
      if (!ref.mounted) return;
      if (CancelToken.isCancel(e)) {
        state = state.copyWith(
          stage: AppUpdateStage.updateAvailable,
          downloadProgress: 0,
          isMinimized: false,
          statusMessage: 'Download cancelado.',
        );
      } else {
        state = state.copyWith(
          stage: AppUpdateStage.error,
          isMinimized: false,
          errorMessage:
              'Falha ao baixar a atualização. Verifique sua internet e tente novamente.',
        );
      }
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        stage: AppUpdateStage.error,
        isMinimized: false,
        errorMessage: 'Não foi possível concluir o download da atualização.',
      );
    }
  }

  Future<void> installDownloadedApk() async {
    final path = _downloadedApkPath;
    if (path != null && File(path).existsSync()) {
      await _launchInstaller(path);
    } else {
      await startDownloadAndInstall();
    }
  }

  Future<void> _launchInstaller(String filePath) async {
    state = state.copyWith(
      stage: AppUpdateStage.installing,
      isMinimized: false,
      statusMessage: 'Abrindo instalador oficial do Android...',
      clearError: true,
    );
    final outcome = await _service.triggerNativeInstall(filePath);
    if (!ref.mounted) return;
    if (outcome == ApkInstallResult.launched) {
      state = state.copyWith(
        stage: AppUpdateStage.readyToInstall,
        statusMessage: 'Confirme "Atualizar" na janela do Android.',
      );
    } else {
      state = state.copyWith(
        stage: AppUpdateStage.error,
        errorMessage: outcome == ApkInstallResult.untrusted
            ? _untrustedMessage
            : 'Não foi possível abrir o instalador. Tente de novo ou baixe pelo site.',
      );
    }
  }

  Future<void> openInstallSettingsAndRetry() async {
    await _service.openInstallPermissionSettings();
    if (!ref.mounted) return;
    state = state.copyWith(
      stage: AppUpdateStage.updateAvailable,
      statusMessage:
          'Após ativar "Permitir desta fonte", volte e toque em "Atualizar".',
    );
  }

  void setMinimized(bool minimized) {
    if (state.isMinimized == minimized) return;
    state = state.copyWith(isMinimized: minimized);
  }

  void cancelDownload() {
    _downloadCancel?.cancel();
  }

  void dismissBanner() {
    state = state.copyWith(dismissedBanner: true);
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>(
  (_) => AppUpdateService(),
);

final appUpdateControllerProvider =
    NotifierProvider<AppUpdateController, AppUpdateState>(
  AppUpdateController.new,
);
