import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/network.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../data/data_providers.dart';
import '../../../data/datasources/local/reference_stations_db.dart';
import '../../../data/models/account_models.dart';
import '../../../data/models/auth_models.dart';
import '../../../data/models/weather_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/widgets/location_picker_map.dart';

enum _RadarLayerMode {
  rain('Chuva', Icons.water_drop_rounded),
  satellite('Satélite IR', Icons.satellite_alt_rounded),
  temperature('Temperatura', Icons.thermostat_rounded),
  wind('Vento', Icons.air_rounded);

  const _RadarLayerMode(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Tela `/radar` fiel a captura oficial (Screenshot #2) com mapa interativo
/// `flutter_map` + tiles RainViewer + grade espacial adaptativa (`5×5`/`3×3`).
class RadarScreen extends ConsumerStatefulWidget {
  const RadarScreen({super.key});

  @override
  ConsumerState<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends ConsumerState<RadarScreen> {
  final MapController _mapController = MapController();
  _RadarLayerMode _layer = _RadarLayerMode.rain;
  BaseMapLayerStyle _baseStyle = BaseMapLayerStyle.streets;
  int _frameIndex = 0;
  bool _playing = false;
  Timer? _playTimer;
  SpatialGridPoint? _probedPoint;

  @override
  void dispose() {
    _playTimer?.cancel();
    super.dispose();
  }

  void _selectRadarLayer(_RadarLayerMode mode) {
    _playTimer?.cancel();
    setState(() {
      _layer = mode;
      _playing = false;
      _frameIndex = 0;
    });
  }

  void _togglePlay(int frameCount) {
    if (frameCount <= 1) return;
    if (_playing) {
      _playTimer?.cancel();
      setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    _playTimer?.cancel();
    _playTimer = Timer.periodic(const Duration(milliseconds: 950), (_) {
      if (!mounted) return;
      setState(() {
        _frameIndex = (_frameIndex + 1) % frameCount;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final auth = ref.watch(authSessionProvider);
    final network = ref.watch(networkQualityProvider);
    final accountId = auth.user?.uid ?? 'guest';
    final locations =
        ref.watch(_radarLocationsProvider(accountId)).value ?? const [];
    final prefs = ref.watch(_radarPrefsProvider(accountId)).value ??
        const UserPreferencesModel();
    final activeLoc = locations.isEmpty
        ? null
        : locations.firstWhere((l) => l.isActive, orElse: () => locations.first);
    final isUnlocked = auth.isAuthenticated && activeLoc != null;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        AdaptiveContentContainer(
          bottomPadding: 32,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Radar de chuva',
                style: context.mcText.headlineLarge?.copyWith(
                  color: mc.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isUnlocked
                    ? '${activeLoc.propertyName} · ${activeLoc.city}, ${activeLoc.stateUf}'
                    : 'Recurso disponível após login e cadastro da sua '
                        'localização (CEP ou PIN no mapa).',
                style: context.mcText.bodyMedium?.copyWith(
                  color: mc.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (!isUnlocked)
                LockedFeatureCard(
                  eyebrow:
                      'Radar DECEA REDEMET + INPE ForTraCC + GOES-19 · Bloqueado',
                  eyebrowIcon: AppIconName.radar,
                  title: 'Radar de Precipitação Bloqueado',
                  message: 'Para visualizar o radar de precipitação ao vivo, '
                      'a trajetória de células convectivas e a triangulação '
                      'das estações, faça login e cadastre sua localização.',
                  primaryLabel: 'Fazer login e cadastrar localização',
                  onPrimary: () => auth.isAuthenticated
                      ? context.push(AppRoutes.locationSetup)
                      : context.push(AppRoutes.login),
                  secondaryLabel:
                      auth.isAuthenticated ? null : 'Criar conta grátis',
                  onSecondary: auth.isAuthenticated
                      ? null
                      : () => context.push('${AppRoutes.login}?mode=register'),
                )
              else
                _buildInteractiveRadar(
                  context,
                  activeLoc: activeLoc,
                  accountId: accountId,
                  metricUnits: prefs.metricUnits,
                  network: network,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInteractiveRadar(
    BuildContext context, {
    required SavedLocationModel activeLoc,
    required String accountId,
    required bool metricUnits,
    required NetworkQualitySnapshot network,
  }) {
    final mc = context.mcColors;
    final timelineAsync = ref.watch(_rainViewerTimelineProvider);
    final gridAsync = ref.watch(
      _spatialGridProvider((
        lat: activeLoc.latitude,
        lon: activeLoc.longitude,
      )),
    );
    final snapAsync = ref.watch(
      _radarSnapshotProvider((
        accountId: accountId,
        location: activeLoc,
      )),
    );

    final timeline = timelineAsync.value?.data;
    final timelineOrigin = timelineAsync.value?.origin ?? DataOrigin.unavailable;
    final grid = gridAsync.value?.data;
    final snapshot = snapAsync.value?.data;

    final activeFrames = _layer == _RadarLayerMode.satellite
        ? (timeline?.satelliteFrames ?? const <LiveRadarFrame>[])
        : (timeline?.frames ?? const <LiveRadarFrame>[]);
    final safeIdx = activeFrames.isEmpty
        ? 0
        : _frameIndex.clamp(0, activeFrames.length - 1);
    final currentFrame = activeFrames.isNotEmpty ? activeFrames[safeIdx] : null;

    final center = LatLng(activeLoc.latitude, activeLoc.longitude);
    final isEco = network.isDataSaverActive;
    final updatedAt = timeline?.fetchedAtUtc ?? grid?.syncedAtUtc;
    final updatedLabel = AppDateFormatters.formatLastSyncCompact(updatedAt);

    final tileOverlay = (timeline != null &&
            currentFrame != null &&
            (_layer == _RadarLayerMode.rain ||
                _layer == _RadarLayerMode.satellite))
        ? TileLayer(
            key: ValueKey('${_layer.name}_${currentFrame.timeEpochSec}'),
            urlTemplate: _layer == _RadarLayerMode.rain
                ? '${timeline.host}${currentFrame.path}/256/{z}/{x}/{y}/2/1_1.png'
                : '${timeline.host}${currentFrame.path}/256/{z}/{x}/{y}/0/0_0.png',
            tileDisplay: const TileDisplay.instantaneous(),
            userAgentPackageName: 'br.app.manejocerto.manejo_certo',
            maxNativeZoom: 7,
          )
        : null;

    final gridMarkers = _buildGridMarkers(
      grid: grid,
      mode: _layer,
      metricUnits: metricUnits,
    );

    final stationMarkers = <Marker>[
      Marker(
        point: center,
        width: 42,
        height: 42,
        alignment: Alignment.topCenter,
        child: Icon(
          Icons.location_pin,
          color: mc.brandPrimary,
          size: 40,
          shadows: const [Shadow(color: Colors.black54, blurRadius: 8)],
        ),
      ),
      if (snapshot != null)
        for (final (station: st, :distanceKm)
            in ReferenceStationsDb.nearestInmetStations(
          latitude: snapshot.latitude,
          longitude: snapshot.longitude,
        ))
          Marker(
            point: LatLng(st.latitude, st.longitude),
            width: 34,
            height: 34,
            child: Tooltip(
              message:
                  '${st.stationCode} · ${st.municipality} ($distanceKm km)',
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xD9101A26),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.statusPendingDot,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.sensors,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Seletor de camada climatica + status Eco/Offline
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cabecalho de status + grade simetrica 2x2 de camadas
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        AppStatusBadge(
                          label: isEco ? 'Grade 3×3 (Eco)' : 'Grade 5×5',
                          tone:
                              isEco ? AppBadgeTone.warning : AppBadgeTone.brand,
                        ),
                        if (timelineOrigin == DataOrigin.staleCache ||
                            !network.isOnline)
                          const AppStatusBadge(
                            label: 'Cache offline',
                            tone: AppBadgeTone.warning,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _RadarLayerButton(
                          mode: _RadarLayerMode.rain,
                          selected: _layer == _RadarLayerMode.rain,
                          onTap: () => _selectRadarLayer(_RadarLayerMode.rain),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _RadarLayerButton(
                          mode: _RadarLayerMode.satellite,
                          selected: _layer == _RadarLayerMode.satellite,
                          onTap: () =>
                              _selectRadarLayer(_RadarLayerMode.satellite),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _RadarLayerButton(
                          mode: _RadarLayerMode.temperature,
                          selected: _layer == _RadarLayerMode.temperature,
                          onTap: () =>
                              _selectRadarLayer(_RadarLayerMode.temperature),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _RadarLayerButton(
                          mode: _RadarLayerMode.wind,
                          selected: _layer == _RadarLayerMode.wind,
                          onTap: () => _selectRadarLayer(_RadarLayerMode.wind),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Mapa principal
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 360,
                  child: Stack(
                    children: [
                      ColoredBox(
                        color: context.isDarkMode
                            ? const Color(0xFF0E1520)
                            : const Color(0xFFE2E8F0),
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: center,
                            initialZoom: 8.5,
                            minZoom: 4,
                            maxZoom: 16,
                            onTap: (_, tapped) => _probeNearestGridPoint(
                              tapped,
                              grid,
                            ),
                          ),
                          children: [
                            buildPublicBaseTileLayer(_baseStyle),
                            if (tileOverlay != null)
                              Opacity(opacity: 0.68, child: tileOverlay),
                            if (gridMarkers.isNotEmpty)
                              MarkerLayer(markers: gridMarkers),
                            MarkerLayer(markers: stationMarkers),
                          ],
                        ),
                      ),
                      // Seletor rapido de mapa base no topo direito
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Column(
                          children: [
                            for (final base in BaseMapLayerStyle.values)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Material(
                                  color: _baseStyle == base
                                      ? AppColors.darkBrandPrimary
                                      : Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () =>
                                        setState(() => _baseStyle = base),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 5,
                                      ),
                                      child: Text(
                                        base.label,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: _baseStyle == base
                                              ? AppColors.darkOnBrand
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Centralizar / Recarregar
                      Positioned(
                        right: 10,
                        bottom: 44,
                        child: Column(
                          children: [
                            Material(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(10),
                              child: IconButton(
                                tooltip: 'Centralizar na propriedade',
                                icon: const Icon(
                                  Icons.my_location,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                onPressed: () =>
                                    _mapController.move(center, 9.0),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Material(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(10),
                              child: IconButton(
                                tooltip: 'Atualizar radar e grade',
                                icon: const Icon(
                                  Icons.refresh,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  ref.invalidate(_rainViewerTimelineProvider);
                                  ref.invalidate(
                                    _spatialGridProvider((
                                      lat: activeLoc.latitude,
                                      lon: activeLoc.longitude,
                                    )),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Atribuicao obrigatoria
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
                            color: Colors.black.withValues(alpha: 0.66),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${baseLayerAttribution(_baseStyle)} · RainViewer · Open-Meteo'
                            '${updatedLabel.isNotEmpty ? ' · Atual. $updatedLabel' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Timeline Play/Pause + Scrubber (RainViewer)
              if (_layer == _RadarLayerMode.rain ||
                  _layer == _RadarLayerMode.satellite) ...[
                const SizedBox(height: 12),
                if (activeFrames.isEmpty)
                  Text(
                    network.isOnline
                        ? 'Sem quadros RainViewer disponíveis no momento.'
                        : 'Modo offline — conecte-se para baixar quadros de radar.',
                    style: context.mcText.bodySmall?.copyWith(
                      color: mc.textSecondary,
                    ),
                  )
                else
                  Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: _playing ? 'Pausar' : 'Reproduzir',
                        onPressed: () => _togglePlay(activeFrames.length),
                        icon: Icon(
                          _playing ? Icons.pause : Icons.play_arrow,
                          color: mc.textPrimary,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Slider(
                              value: safeIdx.toDouble(),
                              min: 0,
                              max: (activeFrames.length - 1)
                                  .clamp(1, 99)
                                  .toDouble(),
                              divisions: activeFrames.length > 1
                                  ? activeFrames.length - 1
                                  : null,
                              activeColor: mc.brandPrimary,
                              onChanged: (v) {
                                _playTimer?.cancel();
                                setState(() {
                                  _playing = false;
                                  _frameIndex = v.round();
                                });
                              },
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      activeFrames.first.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.mcText.labelSmall,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    flex: 2,
                                    child: Text(
                                      currentFrame != null
                                          ? '${currentFrame.label}'
                                              '${currentFrame.isForecast ? ' (prev.)' : ''}'
                                          : '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: context.mcText.labelSmall?.copyWith(
                                        color: mc.brandSoftText,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      activeFrames.last.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                      style: context.mcText.labelSmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ],
          ),
        ),
        if (_probedPoint != null && grid != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _GridProbeCard(
            point: _probedPoint!,
            hourIndex: grid.currentHourIndex,
            metricUnits: metricUnits,
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Text(
            'Toque em qualquer ponto do mapa para sondar a grade espacial '
            'Open-Meteo (${isEco ? '3×3 em Economia Rural' : '5×5 padrão'}). '
            'Os ícones de estação INMET marcam apenas o local, sem medição.',
            style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
          ),
        ),
      ],
    );
  }

  List<Marker> _buildGridMarkers({
    required SpatialWeatherGrid? grid,
    required _RadarLayerMode mode,
    required bool metricUnits,
  }) {
    if (grid == null) return const [];
    if (mode != _RadarLayerMode.temperature && mode != _RadarLayerMode.wind) {
      return const [];
    }
    final hIdx = grid.currentHourIndex;
    final markers = <Marker>[];
    for (final row in grid.points) {
      for (final p in row) {
        final temp = (hIdx >= 0 && hIdx < p.hourlyTemp.length)
            ? p.hourlyTemp[hIdx]
            : 0.0;
        final wind = (hIdx >= 0 && hIdx < p.hourlyWindSpeed.length)
            ? p.hourlyWindSpeed[hIdx]
            : 0.0;
        final label = mode == _RadarLayerMode.temperature
            ? UnitConverter.formatTemp(temp, metricUnits: metricUnits)
            : '${(metricUnits ? wind : wind * 0.621371).round()} ${metricUnits ? 'km/h' : 'mph'}';
        final bgColor = mode == _RadarLayerMode.temperature
            ? _tempColor(temp)
            : _windColor(wind);

        markers.add(
          Marker(
            point: LatLng(p.lat, p.lon),
            width: mode == _RadarLayerMode.wind ? 64 : 50,
            height: 26,
            child: GestureDetector(
              onTap: () => setState(() => _probedPoint = p),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bgColor.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.65)),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }
    return markers;
  }

  void _probeNearestGridPoint(LatLng tapped, SpatialWeatherGrid? grid) {
    if (grid == null || grid.points.isEmpty) return;
    SpatialGridPoint? best;
    var bestDist = double.infinity;
    const distCalc = Distance();
    for (final row in grid.points) {
      for (final p in row) {
        final d = distCalc.as(
          LengthUnit.Kilometer,
          tapped,
          LatLng(p.lat, p.lon),
        );
        if (d < bestDist) {
          bestDist = d;
          best = p;
        }
      }
    }
    if (best != null) {
      setState(() => _probedPoint = best);
    }
  }

  Color _tempColor(double c) {
    if (c >= 32) return const Color(0xFFDC2626);
    if (c >= 27) return const Color(0xFFEA580C);
    if (c >= 22) return const Color(0xFFD97706);
    if (c >= 17) return const Color(0xFF0284C7);
    return const Color(0xFF1D4ED8);
  }

  Color _windColor(double kmh) {
    if (kmh >= 25) return const Color(0xFFDC2626);
    if (kmh >= 15) return const Color(0xFFD97706);
    if (kmh >= 8) return const Color(0xFF0D9488);
    return const Color(0xFF2563EB);
  }
}

class _RadarLayerButton extends StatelessWidget {
  const _RadarLayerButton({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final _RadarLayerMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final fg = selected ? mc.onBrand : mc.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      label: mode.label,
      child: Material(
        color: selected ? mc.brandPrimary : mc.bgCardSubtle,
        borderRadius: AppRadii.mdBorder,
        child: InkWell(
          borderRadius: AppRadii.mdBorder,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: AppRadii.mdBorder,
              border: Border.all(
                color: selected ? mc.brandPrimary : mc.borderSubtle,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(mode.icon, size: 17, color: fg),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    mode.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.mcText.labelLarge?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GridProbeCard extends StatelessWidget {
  const _GridProbeCard({
    required this.point,
    required this.hourIndex,
    required this.metricUnits,
  });

  final SpatialGridPoint point;
  final int hourIndex;
  final bool metricUnits;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    double at(List<double> list) =>
        (hourIndex >= 0 && hourIndex < list.length) ? list[hourIndex] : 0;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCardTopline(
            label:
                'Sonda ${point.lat.toStringAsFixed(2)}, ${point.lon.toStringAsFixed(2)}',
            leading: const AppIcon(AppIconName.location, size: 15),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              _probeItem(
                'Temp.',
                UnitConverter.formatTemp(
                  at(point.hourlyTemp),
                  metricUnits: metricUnits,
                ),
                mc,
              ),
              _probeItem(
                'Umidade',
                '${at(point.hourlyHumidity).round()}%',
                mc,
              ),
              _probeItem(
                'Chuva',
                UnitConverter.formatRain(
                  at(point.hourlyRain),
                  metricUnits: metricUnits,
                ),
                mc,
              ),
              _probeItem(
                'Vento',
                UnitConverter.formatWind(
                  at(point.hourlyWindSpeed),
                  metricUnits: metricUnits,
                ),
                mc,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _probeItem(String label, String value, ManejoCertoThemeColors mc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: mc.textSecondary)),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: mc.textPrimary,
          ),
        ),
      ],
    );
  }
}

final _radarLocationsProvider =
    StreamProvider.family<List<SavedLocationModel>, String>((ref, accountId) {
  return ref.watch(locationsRepositoryProvider).watchLocations(accountId);
});

final _radarPrefsProvider =
    StreamProvider.family<UserPreferencesModel, String>((ref, accountId) {
  return ref
      .watch(accountPreferencesRepositoryProvider)
      .watchPreferences(accountId);
});

final _rainViewerTimelineProvider =
    FutureProvider<CachedResource<LiveRadarTimeline>>((ref) {
  return ref.watch(weatherRepositoryProvider).getRainViewerTimeline();
});

final _spatialGridProvider = FutureProvider.family<
    CachedResource<SpatialWeatherGrid>, ({double lat, double lon})>((ref, loc) {
  return ref.watch(weatherRepositoryProvider).getSpatialGrid(
        bounds: SpatialBounds(
          minLat: loc.lat - 0.85,
          maxLat: loc.lat + 0.85,
          minLon: loc.lon - 0.85,
          maxLon: loc.lon + 0.85,
        ),
      );
});

final _radarSnapshotProvider = FutureProvider.family<
    CachedResource<IntegratedWeatherSnapshot>,
    ({String accountId, SavedLocationModel location})>((ref, args) {
  return ref.watch(weatherRepositoryProvider).getSnapshotForLocation(
        accountId: args.accountId,
        locationId: args.location.id,
        farmName: args.location.propertyName,
        city: args.location.city,
        stateUf: args.location.stateUf,
        latitude: args.location.latitude,
        longitude: args.location.longitude,
        ibgeCode: args.location.ibgeCode,
      );
});
