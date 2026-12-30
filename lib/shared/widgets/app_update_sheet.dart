import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/theme.dart';
import '../../core/update/app_update_service.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_icon.dart';

/// Bottom sheet de atualizacao: um titulo com o estado, uma linha com as
/// versoes e uma unica acao principal. Fechar durante o download so minimiza.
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

  static String _title(AppUpdateState state) => switch (state.stage) {
        AppUpdateStage.checking => 'Procurando atualização',
        AppUpdateStage.needsInstallPermission => 'Falta uma permissão',
        AppUpdateStage.downloading => 'Baixando atualização',
        AppUpdateStage.verifying => 'Conferindo o arquivo',
        AppUpdateStage.readyToInstall => 'Pronta para instalar',
        AppUpdateStage.installing => 'Abrindo o instalador',
        AppUpdateStage.error => 'Não deu certo',
        _ => state.availableRelease != null
            ? 'Nova versão disponível'
            : 'Atualização do aplicativo',
      };

  static String _subtitle(AppUpdateState state) {
    final release = state.availableRelease;
    if (release == null) return 'Versão ${state.installedVersion}';
    final versions =
        'Da ${state.installedVersion} para a ${release.version}';
    return release.sizeLabel.isEmpty
        ? versions
        : '$versions · ${release.sizeLabel}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final state = ref.watch(appUpdateControllerProvider);
    final release = state.availableRelease;
    final inProgress = state.stage == AppUpdateStage.downloading ||
        state.stage == AppUpdateStage.verifying;

    return Container(
      decoration: BoxDecoration(
        color: mc.bgCardStrong,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.hero),
        ),
        border: Border.all(color: mc.borderSubtle),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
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
            const SizedBox(height: 22),
            Text(
              _title(state),
              style: context.mcText.titleLarge?.copyWith(
                color: mc.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _subtitle(state),
              style: context.mcText.bodyMedium?.copyWith(
                color: mc.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (!inProgress &&
                state.stage != AppUpdateStage.error &&
                state.stage != AppUpdateStage.needsInstallPermission &&
                release != null &&
                release.releaseNotes.isNotEmpty)
              _ReleaseNotes(notes: release.releaseNotes),
            const SizedBox(height: 20),
            ..._actions(context, ref, state),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(
    BuildContext context,
    WidgetRef ref,
    AppUpdateState state,
  ) {
    final mc = context.mcColors;
    final controller = ref.read(appUpdateControllerProvider.notifier);
    final release = state.availableRelease;

    Widget message(String text, {Color? color}) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            text,
            style: context.mcText.bodyMedium?.copyWith(
              color: color ?? mc.textSecondary,
            ),
          ),
        );

    switch (state.stage) {
      case AppUpdateStage.needsInstallPermission:
        return [
          message(
            'Na próxima tela, ligue "Permitir desta fonte" e volte ao app. '
            'O Android só pede isso uma vez.',
          ),
          AppButton(
            label: 'Abrir permissão',
            expanded: true,
            onPressed: controller.openInstallSettingsAndRetry,
          ),
        ];

      case AppUpdateStage.downloading:
      case AppUpdateStage.verifying:
        final downloading = state.stage == AppUpdateStage.downloading;
        return [
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: downloading ? state.downloadProgress : null,
                  minHeight: 8,
                  backgroundColor: mc.brandSoftBg,
                  borderRadius: AppRadii.pillBorder,
                  semanticsLabel: _title(state),
                ),
              ),
              if (downloading) ...[
                const SizedBox(width: 12),
                Text(
                  '${(state.downloadProgress * 100).round()}%',
                  style: context.mcText.labelLarge?.copyWith(
                    color: mc.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          AppButton(
            label: 'Continuar usando o app',
            variant: AppButtonVariant.softPill,
            expanded: true,
            onPressed: () {
              controller.setMinimized(true);
              Navigator.of(context, rootNavigator: true).pop();
            },
          ),
          if (downloading)
            _SheetTextButton(
              label: 'Cancelar download',
              onPressed: controller.cancelDownload,
            ),
        ];

      case AppUpdateStage.error:
        return [
          if (state.errorMessage != null)
            message(state.errorMessage!, color: mc.alertWarningText),
          AppButton(
            label: 'Tentar de novo',
            expanded: true,
            onPressed: release != null
                ? controller.startDownloadAndInstall
                : () => controller.checkForUpdates(),
          ),
          if (release != null)
            _SheetTextButton(
              label: 'Baixar pelo site',
              onPressed: () {
                final uri = Uri.tryParse(release.releasePageUrl);
                if (uri != null) {
                  launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
            ),
        ];

      default:
        final ready = state.stage == AppUpdateStage.readyToInstall;
        return [
          if (state.statusMessage != null &&
              state.stage != AppUpdateStage.installing &&
              state.stage != AppUpdateStage.checking)
            message(state.statusMessage!),
          AppButton(
            label: release == null
                ? 'Verificar'
                : ready || state.stage == AppUpdateStage.installing
                    ? 'Instalar'
                    : 'Atualizar',
            loading: state.isBusy,
            expanded: true,
            onPressed: state.isBusy
                ? null
                : release == null
                    ? () => controller.checkForUpdates()
                    : ready
                        ? controller.installDownloadedApk
                        : controller.startDownloadAndInstall,
          ),
        ];
    }
  }
}

/// Novidades recolhidas: ocupam uma linha ate o usuario pedir para ver.
class _ReleaseNotes extends StatefulWidget {
  const _ReleaseNotes({required this.notes});

  final String notes;

  @override
  State<_ReleaseNotes> createState() => _ReleaseNotesState();
}

class _ReleaseNotesState extends State<_ReleaseNotes> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Novidades',
                    style: context.mcText.labelLarge?.copyWith(
                      color: mc.brandSoftText,
                    ),
                  ),
                  Icon(
                    _open
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: mc.brandSoftText,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_open)
          Text(
            widget.notes,
            style: context.mcText.bodyMedium?.copyWith(
              color: mc.textSecondary,
            ),
          ),
      ],
    );
  }
}

class _SheetTextButton extends StatelessWidget {
  const _SheetTextButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: context.mcColors.textSecondary,
            minimumSize: const Size.fromHeight(AppSpacing.minTouchTarget),
            textStyle: context.mcText.labelLarge,
          ),
          onPressed: onPressed,
          child: Text(label),
        ),
      );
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
        ? 'Atualização pronta'
        : isDownloading
            ? 'Baixando atualização'
            : isVerifying
                ? 'Conferindo o arquivo'
                : 'Nova versão ${release.version}';
    final subtitleText = isReady
        ? 'Toque para instalar'
        : isDownloading
            ? '${(state.downloadProgress * 100).round()}%'
            : isVerifying
                ? 'Falta pouco'
                : 'Toque para atualizar';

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

/// Card de versao exibido em Mais / Conta / Preferencias: versao e uma acao.
class AppUpdateHubCard extends ConsumerWidget {
  const AppUpdateHubCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final state = ref.watch(appUpdateControllerProvider);
    final controller = ref.read(appUpdateControllerProvider.notifier);
    final release = state.availableRelease;
    final inProgress = state.stage == AppUpdateStage.downloading ||
        state.stage == AppUpdateStage.verifying;
    final hasError = state.errorMessage != null;
    final detail = state.errorMessage ??
        (release != null
            ? 'Você usa a ${state.installedVersion}'
            : state.statusMessage);

    // Com letra grande, o botao vai para baixo para nao espremer o texto.
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          release != null
              ? 'Nova versão ${release.version}'
              : 'Versão ${state.installedVersion}',
          style: context.mcText.titleSmall?.copyWith(
            color: mc.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (detail != null)
          Text(
            detail,
            style: context.mcText.bodySmall?.copyWith(
              color: hasError ? mc.alertWarningText : mc.textSecondary,
            ),
          ),
      ],
    );
    final button = AppButton(
      label: release == null
          ? 'Verificar'
          : inProgress
              ? 'Acompanhar'
              : 'Atualizar',
      expanded: stacked,
      loading: state.stage == AppUpdateStage.checking,
      variant: release != null
          ? AppButtonVariant.primary
          : AppButtonVariant.softPill,
      onPressed: () async {
        if (release == null) {
          await controller.checkForUpdates();
          if (!context.mounted ||
              !ref.read(appUpdateControllerProvider).hasUpdate) {
            return;
          }
        }
        if (context.mounted) await AppUpdateSheet.show(context);
      },
    );

    return AppCard(
      highlighted: state.hasUpdate,
      child: stacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [texts, const SizedBox(height: 12), button],
            )
          : Row(
              children: [
                Expanded(child: texts),
                const SizedBox(width: 12),
                button,
              ],
            ),
    );
  }
}
