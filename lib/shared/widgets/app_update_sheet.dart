import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/theme.dart';
import '../../core/update/app_update_service.dart';
import 'app_badge.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_icon.dart';

/// Bottom sheet completa de verificacao, explicacao de permissao, download com
/// progresso e instalacao direta do APK pelo proprio aplicativo.
class AppUpdateSheet extends ConsumerWidget {
  const AppUpdateSheet({super.key});

  static Future<void> show(BuildContext context) async {
    final container = ProviderScope.containerOf(context, listen: false);
    container.read(appUpdateControllerProvider.notifier).setMinimized(false);
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AppUpdateSheet(),
    );
    final current = container.read(appUpdateControllerProvider);
    if (current.stage == AppUpdateStage.downloading ||
        current.stage == AppUpdateStage.verifying ||
        current.stage == AppUpdateStage.readyToInstall) {
      container.read(appUpdateControllerProvider.notifier).setMinimized(true);
    }
  }

  String _formatBytesMb(int bytes) {
    if (bytes <= 0) return '0,0 MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final state = ref.watch(appUpdateControllerProvider);
    final controller = ref.read(appUpdateControllerProvider.notifier);
    final release = state.availableRelease;

    return Container(
      decoration: BoxDecoration(
        color: mc.bgCardStrong,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.hero),
        ),
        border: Border.all(color: mc.borderSubtle),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: mc.divider,
                  borderRadius: AppRadii.pillBorder,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const AppIconBadge(icon: AppIconName.download, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        release != null
                            ? 'Nova versão ${release.tagName}'
                            : 'Atualização do aplicativo',
                        style: context.mcText.titleLarge?.copyWith(
                          color: mc.textPrimary,
                        ),
                      ),
                      Text(
                        'Instalada no aparelho: v${state.installedVersion}',
                        style: context.mcText.bodySmall?.copyWith(
                          color: mc.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (release != null && release.sizeLabel.isNotEmpty)
                  AppStatusBadge(
                    label: release.sizeLabel,
                    tone: AppBadgeTone.brand,
                  ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Minimizar',
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  onPressed: () {
                    controller.setMinimized(true);
                    Navigator.of(context, rootNavigator: true).pop();
                  },
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: mc.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (release != null && release.releaseNotes.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: mc.bgCardSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: mc.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Novidades desta versão',
                      style: context.mcText.labelLarge?.copyWith(
                        color: mc.brandSoftText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      release.releaseNotes,
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (state.stage == AppUpdateStage.needsInstallPermission) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: mc.alertIconBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: mc.alertWarningBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Autorização única do Android',
                      style: context.mcText.titleSmall?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Como o app ainda é instalado direto pelo GitHub (fora da Play Store), '
                      'o Android pede uma única vez para você ligar "Permitir desta fonte" para o Manejo Certo. '
                      'Seus dados e login continuam intactos.',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Abrir permissão e continuar',
                icon: AppIconName.settings,
                expanded: true,
                onPressed: controller.openInstallSettingsAndRetry,
              ),
            ] else if (state.stage == AppUpdateStage.downloading ||
                state.stage == AppUpdateStage.verifying) ...[
              LinearProgressIndicator(
                value: state.stage == AppUpdateStage.verifying
                    ? null
                    : state.downloadProgress,
                minHeight: 8,
                borderRadius: AppRadii.pillBorder,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      state.statusMessage ?? 'Baixando atualização...',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (state.stage == AppUpdateStage.downloading)
                    Text(
                      '${(state.downloadProgress * 100).round()}% · ${_formatBytesMb(state.downloadedBytes)}',
                      style: context.mcText.labelSmall?.copyWith(
                        color: mc.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Minimizar',
                      variant: AppButtonVariant.softPill,
                      expanded: true,
                      onPressed: () {
                        controller.setMinimized(true);
                        Navigator.of(context, rootNavigator: true).pop();
                      },
                    ),
                  ),
                  if (state.stage == AppUpdateStage.downloading) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppButton(
                        label: 'Cancelar',
                        variant: AppButtonVariant.quiet,
                        expanded: true,
                        onPressed: controller.cancelDownload,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Você pode minimizar e continuar usando o app normalmente — avisaremos assim que ficar pronto para instalar.',
                textAlign: TextAlign.center,
                style: context.mcText.bodySmall?.copyWith(
                  color: mc.textSecondary,
                ),
              ),
            ] else ...[
              if (state.errorMessage != null) ...[
                Text(
                  state.errorMessage!,
                  style: context.mcText.bodySmall?.copyWith(
                    color: mc.alertWarningText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
              ] else if (state.statusMessage != null) ...[
                Text(
                  state.statusMessage!,
                  style: context.mcText.bodySmall?.copyWith(
                    color: mc.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (release != null)
                AppButton(
                  label: state.stage == AppUpdateStage.readyToInstall
                      ? 'Instalar agora (${release.tagName})'
                      : 'Baixar e atualizar agora (${release.tagName})',
                  icon: AppIconName.download,
                  loading: state.stage == AppUpdateStage.installing,
                  expanded: true,
                  onPressed: state.isBusy
                      ? null
                      : (state.stage == AppUpdateStage.readyToInstall
                          ? controller.installDownloadedApk
                          : controller.startDownloadAndInstall),
                )
              else
                AppButton(
                  label: 'Verificar atualizações agora',
                  icon: AppIconName.refresh,
                  loading: state.stage == AppUpdateStage.checking,
                  expanded: true,
                  onPressed: state.isBusy
                      ? null
                      : () => controller.checkForUpdates(),
                ),
            ],
            const SizedBox(height: 8),
            AppButton(
              label: 'Abrir página de Releases no GitHub',
              variant: AppButtonVariant.quiet,
              expanded: true,
              onPressed: () {
                final uri = Uri.tryParse(
                  release?.releasePageUrl ?? AppUpdateService.releasesWebUrl,
                );
                if (uri != null) {
                  launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner discreto exibido no topo do painel Hoje somente quando existe
/// versao mais nova publicada no GitHub Releases.
class AppUpdateAvailableBanner extends ConsumerWidget {
  const AppUpdateAvailableBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateControllerProvider);
    final release = state.availableRelease;
    if (!state.hasUpdate || release == null || state.dismissedBanner) {
      return const SizedBox.shrink();
    }

    final mc = context.mcColors;
    final isDownloading = state.stage == AppUpdateStage.downloading;
    final isVerifying = state.stage == AppUpdateStage.verifying;
    final isReady = state.stage == AppUpdateStage.readyToInstall;
    final titleText = isReady
        ? 'Atualização ${release.tagName} pronta para instalar'
        : isDownloading
            ? 'Baixando ${release.tagName} (${(state.downloadProgress * 100).round()}%)'
            : isVerifying
                ? 'Verificando ${release.tagName} (SHA-256)...'
                : 'Atualização ${release.tagName} disponível';
    final subtitleText = isReady
        ? 'Download concluído! Toque para abrir o instalador do Android.'
        : isDownloading
            ? 'Baixando em segundo plano — toque para acompanhar.'
            : 'Toque para baixar e atualizar direto pelo aplicativo (atual: v${state.installedVersion}).';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        highlighted: true,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () => isReady
            ? ref.read(appUpdateControllerProvider.notifier).installDownloadedApk()
            : AppUpdateSheet.show(context),
        child: Row(
          children: [
            const AppIconBadge(icon: AppIconName.download, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    style: context.mcText.titleSmall?.copyWith(
                      color: mc.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitleText,
                    style: context.mcText.bodySmall?.copyWith(
                      color: mc.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Dispensar aviso',
              onPressed: () =>
                  ref.read(appUpdateControllerProvider.notifier).dismissBanner(),
              icon: Icon(Icons.close, size: 18, color: mc.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pilula flutuante discreta exibida quando o usuario minimiza o pop-up durante
/// o download da atualizacao, permitindo continuar navegando por todas as telas.
class AppUpdateFloatingPill extends ConsumerWidget {
  const AppUpdateFloatingPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateControllerProvider);
    final release = state.availableRelease;
    if (!state.showFloatingPill || release == null) {
      return const SizedBox.shrink();
    }

    final mc = context.mcColors;
    final isReady = state.stage == AppUpdateStage.readyToInstall;
    final isVerifying = state.stage == AppUpdateStage.verifying;
    final pct = (state.downloadProgress * 100).round();

    return Material(
      color: isReady ? mc.brandPrimary : mc.bgCardStrong,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.28),
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: () {
          if (isReady) {
            ref
                .read(appUpdateControllerProvider.notifier)
                .installDownloadedApk();
          } else {
            AppUpdateSheet.show(context);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillBorder,
            border: Border.all(
              color: isReady
                  ? Colors.white.withValues(alpha: 0.35)
                  : mc.brandPrimary.withValues(alpha: 0.55),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isReady)
                Icon(Icons.install_mobile_rounded, size: 16, color: mc.onBrand)
              else
                SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    value: isVerifying ? null : state.downloadProgress,
                    color: mc.brandPrimary,
                  ),
                ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isReady
                      ? 'Instalar ${release.tagName}'
                      : isVerifying
                          ? 'Validando...'
                          : 'Baixando $pct%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.labelLarge?.copyWith(
                    color: isReady ? mc.onBrand : mc.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card de versao e autoatualizacao exibido em Mais / Conta / Preferencias.
class AppUpdateHubCard extends ConsumerWidget {
  const AppUpdateHubCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final state = ref.watch(appUpdateControllerProvider);
    final controller = ref.read(appUpdateControllerProvider.notifier);
    final release = state.availableRelease;

    return AppCard(
      highlighted: state.hasUpdate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCardTopline(
            label: 'Versão e Atualização',
            leading: const AppIcon(AppIconName.download, size: 16),
            trailing: AppStatusBadge(
              label: release != null
                  ? 'Nova ${release.tagName}'
                  : 'v${state.installedVersion}',
              tone: release != null ? AppBadgeTone.brand : AppBadgeTone.neutral,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            release != null
                ? 'A versão ${release.tagName} já está pronta para baixar e instalar direto por aqui, sem abrir o navegador.'
                : (state.statusMessage ??
                    'Versão instalada: v${state.installedVersion}. Confira quando quiser se há um APK novo no GitHub.'),
            style: context.mcText.bodySmall?.copyWith(
              color: mc.textSecondary,
            ),
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 6),
            Text(
              state.errorMessage!,
              style: context.mcText.bodySmall?.copyWith(
                color: mc.alertWarningText,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: release != null
                      ? 'Atualizar (${release.tagName})'
                      : 'Verificar atualizações',
                  icon: release != null
                      ? AppIconName.download
                      : AppIconName.refresh,
                  loading: state.stage == AppUpdateStage.checking,
                  variant: release != null
                      ? AppButtonVariant.primary
                      : AppButtonVariant.softPill,
                  expanded: true,
                  onPressed: state.isBusy
                      ? null
                      : () async {
                          if (release != null) {
                            await AppUpdateSheet.show(context);
                          } else {
                            await controller.checkForUpdates();
                            if (!context.mounted) return;
                            if (ref.read(appUpdateControllerProvider).hasUpdate) {
                              await AppUpdateSheet.show(context);
                            }
                          }
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
