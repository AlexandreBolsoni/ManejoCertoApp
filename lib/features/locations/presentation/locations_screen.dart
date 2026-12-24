import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/network.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/theme.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/auth_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/widgets/location_picker_map.dart';

/// Tela `/talhoes` (aba `Locais`) fiel a captura oficial (Screenshot #3).
class LocationsScreen extends ConsumerWidget {
  const LocationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final auth = ref.watch(authSessionProvider);
    final network = ref.watch(networkQualityProvider);
    final accountId = auth.user?.uid ?? 'guest';
    final locationsAsync = ref.watch(_savedLocationsProvider(accountId));
    final locations = locationsAsync.value ?? const <SavedLocationModel>[];

    final topInset = AppBreakpoints.of(context).isCompact
        ? MediaQuery.paddingOf(context).top + 68
        : 0.0;

    return RefreshIndicator(
      edgeOffset: topInset,
      displacement: 30,
      onRefresh: () async {
        if (auth.isAuthenticated) {
          await ref
              .read(locationsRepositoryProvider)
              .pullFromRemote(accountId, forceOnlineAttempt: true);
        }
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
        AdaptiveContentContainer(
          bottomPadding: 32,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Localizações',
                style: context.mcText.headlineLarge?.copyWith(
                  color: mc.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Gerencie suas localizações salvas no Firestore: adicione várias '
                'propriedades, edite o CEP/PIN ou remova quando precisar.',
                style: context.mcText.bodyMedium?.copyWith(
                  color: mc.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: '+ Nova localização',
                expanded: true,
                onPressed: () => context.push(AppRoutes.locationSetup),
              ),
              const SizedBox(height: AppSpacing.md),
              if (!auth.isAuthenticated)
                LockedFeatureCard(
                  eyebrow: 'Firestore · Localizações',
                  eyebrowIcon: AppIconName.location,
                  title: 'Entre para gerenciar suas Localizações',
                  message: 'Entre com sua conta (e-mail/senha ou Google) para '
                      'visualizar, cadastrar, editar e apagar suas '
                      'localizações salvas na nuvem.',
                  primaryLabel: 'Fazer login e cadastrar localização',
                  onPrimary: () => context.push(AppRoutes.login),
                  secondaryLabel: 'Criar conta grátis',
                  onSecondary: () =>
                      context.push('${AppRoutes.login}?mode=register'),
                )
              else if (locations.isEmpty)
                AppEmptyState(
                  icon: AppIconName.location,
                  title: 'Nenhuma localização cadastrada',
                  message: 'Toque em "+ Nova localização" acima para buscar '
                      'seu CEP ou município (offline IBGE) e salvar sua '
                      'primeira propriedade.',
                  actionLabel: 'Cadastrar agora',
                  onAction: () => context.push(AppRoutes.locationSetup),
                )
              else
                AdaptiveBentoGrid(
                  items: [
                    for (final loc in locations)
                      AdaptiveBentoItem(
                        child: _LocationCard(
                          location: loc,
                          isOffline: !network.isOnline,
                          onActivate: () => ref
                              .read(locationsRepositoryProvider)
                              .setActiveLocation(accountId, loc.id),
                          onEdit: () => context.push(
                            AppRoutes.locationSetup,
                            extra: loc,
                          ),
                          onDelete: () => _confirmDelete(
                            context,
                            ref,
                            accountId,
                            loc,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String accountId,
    SavedLocationModel loc,
  ) async {
    final mc = context.mcColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover localização?'),
        content: Text('Excluir "${loc.propertyName}" (${loc.city}, ${loc.stateUf})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: mc.dangerSolid,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(locationsRepositoryProvider)
          .deleteLocation(accountId, loc.id);
    }
  }
}

final _savedLocationsProvider =
    StreamProvider.family<List<SavedLocationModel>, String>((ref, accountId) {
  return ref.watch(locationsRepositoryProvider).watchLocations(accountId);
});

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.location,
    required this.isOffline,
    required this.onActivate,
    required this.onEdit,
    required this.onDelete,
  });

  final SavedLocationModel location;
  final bool isOffline;
  final VoidCallback onActivate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final cropsLabel = location.individualCrops.join(' · ');
    final pinPoint = LatLng(location.latitude, location.longitude);

    return AppCard(
      highlighted: location.isActive,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCardTopline(
                label: '${location.city}, ${location.stateUf}',
                leading: const AppIcon(AppIconName.location, size: 16),
                trailing: AppStatusBadge(
                  label: location.isActive ? 'Ativa' : location.syncStatus,
                  tone: location.isActive
                      ? AppBadgeTone.brand
                      : AppBadgeTone.neutral,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(location.propertyName, style: context.mcText.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${cropsLabel.isNotEmpty ? '$cropsLabel · ' : ''}'
                '${location.areaHa.toStringAsFixed(1)} ha'
                '${location.cep.isNotEmpty ? ' · CEP ${location.cep}' : ''}',
                style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
              ),
              const SizedBox(height: AppSpacing.sm),
              // Mini-mapa estatico mostrando o PIN exato escolhido pelo usuario
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 126,
                  child: Stack(
                    children: [
                      IgnorePointer(
                        child: ColoredBox(
                          color: context.isDarkMode
                              ? const Color(0xFF0E1520)
                              : const Color(0xFFE2E8F0),
                          child: FlutterMap(
                            options: MapOptions(
                              initialCenter: pinPoint,
                              initialZoom: 13.5,
                              interactionOptions: const InteractionOptions(
                                flags: InteractiveFlag.none,
                              ),
                            ),
                            children: [
                              buildPublicBaseTileLayer(BaseMapLayerStyle.streets),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: pinPoint,
                                    width: 38,
                                    height: 38,
                                    alignment: Alignment.topCenter,
                                    child: Icon(
                                      Icons.location_pin,
                                      color: mc.brandPrimary,
                                      size: 36,
                                      shadows: const [
                                        Shadow(
                                          color: Colors.black54,
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.68),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.push_pin_rounded,
                                size: 12,
                                color: AppColors.darkBrandPrimary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'PIN ${location.latitude.toStringAsFixed(4)}, '
                                  '${location.longitude.toStringAsFixed(4)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                              Text(
                                isOffline ? 'Offline · © OSM' : '© OSM',
                                style: const TextStyle(
                                  color: Color(0xCCFFFFFF),
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.sm),
              if (!location.isActive) ...[
                AppButton(
                  label: 'Tornar ativa',
                  variant: AppButtonVariant.softPill,
                  expanded: true,
                  onPressed: onActivate,
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Editar',
                      icon: AppIconName.sliders,
                      variant: AppButtonVariant.quiet,
                      expanded: true,
                      onPressed: onEdit,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton(
                      label: 'Remover',
                      variant: AppButtonVariant.danger,
                      expanded: true,
                      onPressed: onDelete,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
