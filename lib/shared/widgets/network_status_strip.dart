import 'package:flutter/material.dart';

import '../../core/network/network_quality_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import '../../core/utils/date_formatters.dart';

/// Aviso discreto de estado de rede, pendencias da outbox e ultima atualizacao.
/// Espelha `.network-status-strip` / `.network-status-pill` de
/// `ManejoCerto/src/layouts/DashboardLayout.tsx` (linhas 388-436) e `dashboard.css:13984-14057`.
class NetworkStatusStrip extends StatelessWidget {
  const NetworkStatusStrip({
    super.key,
    required this.network,
    required this.pendingWritesCount,
    this.lastSyncAt,
    this.onTapDataSaver,
    this.showAlwaysLastSync = true,
  });

  final NetworkQualitySnapshot network;
  final int pendingWritesCount;
  final DateTime? lastSyncAt;
  final VoidCallback? onTapDataSaver;
  final bool showAlwaysLastSync;

  @override
  Widget build(BuildContext context) {
    final pills = <Widget>[];
    final lastSyncLabel = AppDateFormatters.formatLastSyncCompact(lastSyncAt);

    if (!network.isOnline) {
      final text = lastSyncLabel.isNotEmpty
          ? 'Offline · Dados de $lastSyncLabel'
          : 'Offline · Usando cache local';
      pills.add(
        _StatusPillChip(
          dotColor: AppColors.statusOfflineDot,
          borderColor: AppColors.statusOfflineDot.withValues(alpha: 0.42),
          label: text,
        ),
      );
    }

    if (pendingWritesCount > 0) {
      final countLabel = pendingWritesCount == 1
          ? '1 registro pendente'
          : '$pendingWritesCount registros pendentes';
      final suffix = network.isOnline
          ? ' · sincronizando...'
          : ' · enviará ao reconectar';
      pills.add(
        _StatusPillChip(
          dotColor: AppColors.statusPendingDot,
          borderColor: AppColors.statusPendingDot.withValues(alpha: 0.42),
          label: '$countLabel$suffix',
        ),
      );
    }

    if (network.isOnline && network.isDataSaverActive) {
      final saverLabel = network.manualRuralDataSaver
          ? 'Modo Economia Rural ativo'
          : 'Modo Economia ativo (${network.transportLabel} · sinal lento)';
      pills.add(
        _StatusPillChip(
          dotColor: AppColors.statusOnlineDot,
          borderColor: AppColors.statusOnlineDot.withValues(alpha: 0.4),
          label: saverLabel,
          onTap: onTapDataSaver,
        ),
      );
    } else if (network.isOnline && showAlwaysLastSync) {
      final text = lastSyncLabel.isNotEmpty
          ? 'Última atualização: $lastSyncLabel'
          : 'Sem sincronização salva ainda';
      pills.add(
        _StatusPillChip(
          dotColor: lastSyncLabel.isNotEmpty
              ? AppColors.statusOnlineDot
              : context.mcColors.textMuted,
          borderColor: context.mcColors.networkPillBorder,
          label: text,
        ),
      );
    }

    if (pills.isEmpty) {
      return const SizedBox.shrink();
    }

    return Semantics(
      liveRegion: true,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: pills,
      ),
    );
  }
}

class _StatusPillChip extends StatelessWidget {
  const _StatusPillChip({
    required this.dotColor,
    required this.borderColor,
    required this.label,
    this.onTap,
  });

  final Color dotColor;
  final Color borderColor;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: mc.networkPillBg,
        borderRadius: AppRadii.pillBorder,
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: context.mcText.labelSmall?.copyWith(
                color: mc.networkPillText,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      borderRadius: AppRadii.pillBorder,
      onTap: onTap,
      child: content,
    );
  }
}
