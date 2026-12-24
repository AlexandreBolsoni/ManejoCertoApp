import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/theme/theme.dart';
import '../../../../shared/widgets/widgets.dart';

enum BaseMapLayerStyle {
  streets('Ruas'),
  satellite('Satélite'),
  terrain('Relevo');

  const BaseMapLayerStyle(this.label);
  final String label;
}

/// Mapa base compartilhado sem chave CARTO hardcoded (`AppEnv.cartoApiKey` opcional).
TileLayer buildPublicBaseTileLayer(BaseMapLayerStyle style) {
  return switch (style) {
    BaseMapLayerStyle.satellite => TileLayer(
        urlTemplate:
            'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
        userAgentPackageName: 'br.app.manejocerto.manejo_certo',
        maxNativeZoom: 18,
      ),
    BaseMapLayerStyle.terrain => TileLayer(
        urlTemplate: 'https://tile.opentopomap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'br.app.manejocerto.manejo_certo',
        maxNativeZoom: 17,
      ),
    BaseMapLayerStyle.streets => AppEnv.cartoApiKey.isNotEmpty
        ? TileLayer(
            urlTemplate:
                'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png?api_key=${AppEnv.cartoApiKey}',
            userAgentPackageName: 'br.app.manejocerto.manejo_certo',
            maxNativeZoom: 19,
          )
        : TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'br.app.manejocerto.manejo_certo',
            maxNativeZoom: 19,
          ),
  };
}

String baseLayerAttribution(BaseMapLayerStyle style) {
  return switch (style) {
    BaseMapLayerStyle.satellite => '© Esri · World Imagery',
    BaseMapLayerStyle.terrain => '© OpenStreetMap · © OpenTopoMap',
    BaseMapLayerStyle.streets => AppEnv.cartoApiKey.isNotEmpty
        ? '© CARTO · © OpenStreetMap'
        : '© OpenStreetMap contributors',
  };
}

/// Seletor interativo de PIN no mapa (`flutter_map`) para `/configurar-localizacao`.
class LocationPickerMap extends StatefulWidget {
  const LocationPickerMap({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onPointChanged,
    this.isOffline = false,
  });

  final double latitude;
  final double longitude;
  final ValueChanged<LatLng> onPointChanged;
  final bool isOffline;

  @override
  State<LocationPickerMap> createState() => _LocationPickerMapState();
}

class _LocationPickerMapState extends State<LocationPickerMap> {
  final MapController _mapController = MapController();
  BaseMapLayerStyle _style = BaseMapLayerStyle.streets;
  bool _locatingGps = false;
  String? _gpsMessage;

  @override
  void didUpdateWidget(covariant LocationPickerMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final moved = (oldWidget.latitude - widget.latitude).abs() > 0.0005 ||
        (oldWidget.longitude - widget.longitude).abs() > 0.0005;
    if (moved) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _mapController.move(LatLng(widget.latitude, widget.longitude), 13.0);
      });
    }
  }

  Future<void> _useCurrentGps() async {
    setState(() {
      _locatingGps = true;
      _gpsMessage = null;
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        setState(() {
          _gpsMessage = 'Ative o GPS do aparelho ou toque no mapa para posicionar.';
        });
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _gpsMessage =
              'Permissão de GPS negada. Você pode tocar no mapa manualmente.';
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final target = LatLng(pos.latitude, pos.longitude);
      widget.onPointChanged(target);
      _mapController.move(target, 14.0);
      setState(() => _gpsMessage = 'PIN ajustado pela posição do GPS.');
    } catch (_) {
      setState(() {
        _gpsMessage =
            'Não foi possível obter o GPS agora. Toque diretamente no mapa.';
      });
    } finally {
      if (mounted) setState(() => _locatingGps = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final point = LatLng(widget.latitude, widget.longitude);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 6,
              children: [
                for (final style in BaseMapLayerStyle.values)
                  _MapStylePill(
                    label: style.label,
                    selected: _style == style,
                    onTap: () => setState(() => _style = style),
                  ),
              ],
            ),
            AppButton(
              label: _locatingGps ? 'Localizando...' : 'Usar GPS',
              icon: AppIconName.navigation,
              variant: AppButtonVariant.quiet,
              loading: _locatingGps,
              onPressed: _useCurrentGps,
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 240,
            child: Stack(
              children: [
                ColoredBox(
                  color: context.isDarkMode
                      ? const Color(0xFF161C24)
                      : const Color(0xFFE2E8F0),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: point,
                      initialZoom: 12.0,
                      minZoom: 4,
                      maxZoom: 18,
                      onTap: (_, latLng) => widget.onPointChanged(latLng),
                    ),
                    children: [
                      buildPublicBaseTileLayer(_style),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 44,
                            height: 44,
                            alignment: Alignment.topCenter,
                            child: Icon(
                              Icons.location_pin,
                              size: 42,
                              color: mc.brandPrimary,
                              shadows: const [
                                Shadow(color: Colors.black54, blurRadius: 8),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 8,
                  bottom: 8,
                  right: 52,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.isOffline
                          ? 'Offline · toque ou informe CEP · ${baseLayerAttribution(_style)}'
                          : 'Toque no mapa para mover o PIN · ${baseLayerAttribution(_style)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(10),
                    child: IconButton(
                      tooltip: 'Centralizar no PIN',
                      icon: const Icon(
                        Icons.my_location,
                        size: 18,
                        color: Colors.white,
                      ),
                      onPressed: () => _mapController.move(point, 13.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Coordenadas do PIN: ${widget.latitude.toStringAsFixed(5)}, '
          '${widget.longitude.toStringAsFixed(5)}'
          '${_gpsMessage != null ? ' · $_gpsMessage' : ''}',
          style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
        ),
      ],
    );
  }
}

class _MapStylePill extends StatelessWidget {
  const _MapStylePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Material(
      color: selected ? mc.brandPrimary : mc.bgCardSubtle,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillBorder,
            border: Border.all(
              color: selected ? mc.brandPrimary : mc.borderSubtle,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: context.mcText.labelSmall?.copyWith(
              color: selected ? mc.onBrand : mc.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
