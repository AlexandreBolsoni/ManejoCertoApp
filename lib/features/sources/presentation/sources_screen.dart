import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/responsive.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../data/local/database_providers.dart';
import '../../../shared/widgets/widgets.dart';

/// Tela `/fontes` (`Bases e Fontes`) fiel a captura oficial (Screenshot #8).
class SourcesScreen extends ConsumerWidget {
  const SourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final lastWeatherSync = ref.watch(lastWeatherSyncAtProvider).value;
    final weatherLabel = AppDateFormatters.formatLastSyncCompact(lastWeatherSync);

    final providers = [
      (
        icon: AppIconName.alertTriangle,
        title: 'INMET · Defesa Civil (199)',
        subtitle: 'Avisos oficiais de tempestade, raios e enchentes',
        pill: 'UF / IBGE',
        status: 'Endpoint oficial radarmeteorologico.com.br',
        highlighted: false,
      ),
      (
        icon: AppIconName.location,
        title: 'Open-Meteo · Previsão & Grade',
        subtitle: 'Série horária 7 dias, ET₀, CAPE e grade 5×5 / 3×3 Eco',
        pill: weatherLabel.isNotEmpty ? 'Cache ok' : 'Standby',
        status: weatherLabel.isNotEmpty
            ? 'Última coleta: $weatherLabel'
            : 'Aguardando primeira localização ativa',
        highlighted: true,
      ),
      (
        icon: AppIconName.radar,
        title: 'RainViewer · Radar',
        subtitle: 'Mosaico global de precipitação em tiles raster',
        pill: 'TTL 10 min',
        status: 'Sem chave embutida no app',
        highlighted: false,
      ),
      (
        icon: AppIconName.chart,
        title: 'CEPEA / ESALQ · AgroDoc · Painel',
        subtitle: 'Café, boi gordo, soja, milho e trigo via API Vercel',
        pill: 'CC BY-NC 4.0',
        status: 'Sem preços congelados em falha de rede',
        highlighted: false,
      ),
      (
        icon: AppIconName.sprout,
        title: 'CEASA-ES (Grande Vitória)',
        subtitle: 'Espelho diário /data/ceasa-es-latest.json (~4,4 kB gzip)',
        pill: 'Seg–Sex',
        status: 'Coleta automatizada 10h e 14h BRT',
        highlighted: false,
      ),
      (
        icon: AppIconName.shield,
        title: 'Banco Local Offline (Drift SQLite)',
        subtitle: '11 tabelas locais + outbox transacional multi-isolate',
        pill: 'Ativo',
        status: 'Persistência offline-first garantida',
        highlighted: false,
      ),
    ];

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        AdaptiveContentContainer(
          bottomPadding: 32,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Bases e Fontes',
                style: context.mcText.headlineLarge?.copyWith(
                  color: mc.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Toque em qualquer base meteorológica ou de mercado para ver '
                'o status e a origem dos dados da sua região.',
                style: context.mcText.bodyMedium?.copyWith(
                  color: mc.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final item in providers) ...[
                AppCard(
                  highlighted: item.highlighted,
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(item.title),
                      content: Text('${item.subtitle}\n\n${item.status}'),
                      actions: [
                        FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Fechar'),
                        ),
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: mc.brandSoftBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: AppIcon(
                              item.icon,
                              size: 18,
                              color: mc.brandSoftText,
                            ),
                          ),
                          const Spacer(),
                          AppStatusBadge(
                            label: item.pill,
                            tone: item.highlighted
                                ? AppBadgeTone.brand
                                : AppBadgeTone.neutral,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(item.title, style: context.mcText.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        style: context.mcText.bodySmall?.copyWith(
                          color: mc.textSecondary,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.status,
                              style: context.mcText.labelLarge?.copyWith(
                                color: mc.brandSoftText,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          AppIcon(
                            AppIconName.chevron,
                            size: 16,
                            color: mc.textMuted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
