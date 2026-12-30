import '../../../core/utils/input_sanitizer.dart';
import '../../models/weather_models.dart';

/// Locais das estacoes INMET (sem medicoes) e metadados das fontes de dados.
class ReferenceStationsDb {
  const ReferenceStationsDb._();

  static const List<ApiProviderMetadata> officialDataSources = [
    ApiProviderMetadata(
      id: 'firebase_cloud',
      category: 'Nuvem, Auth & Firestore',
      name: 'Firebase Cloud',
      docsUrl: 'https://firebase.google.com/docs',
      endpointPattern: 'Cloud Firestore / Firebase Auth',
      status: 'standby',
      lastSyncAt: 'não sincronizado',
      isLiveSource: true,
    ),
    ApiProviderMetadata(
      id: 'open_meteo',
      category: 'Previsão e grade espacial',
      name: 'Open-Meteo API',
      docsUrl: 'https://open-meteo.com/en/docs',
      endpointPattern: 'https://api.open-meteo.com/v1/forecast',
      status: 'online',
      lastSyncAt: 'aguardando',
      isLiveSource: true,
    ),
    ApiProviderMetadata(
      id: 'official_alerts',
      category: 'Alertas oficiais (UF)',
      name: 'Radar Meteorológico · INMET / Defesa Civil',
      docsUrl: 'https://alertas2.inmet.gov.br/',
      endpointPattern: 'https://radarmeteorologico.com.br/api/v1/alertas',
      status: 'online',
      lastSyncAt: 'aguardando',
      isLiveSource: true,
    ),
    ApiProviderMetadata(
      id: 'rainviewer',
      category: 'Radar de precipitação e satélite',
      name: 'RainViewer API',
      docsUrl: 'https://www.rainviewer.com/api.html',
      endpointPattern: 'https://api.rainviewer.com/public/weather-maps.json',
      status: 'online',
      lastSyncAt: 'aguardando',
      isLiveSource: true,
    ),
    ApiProviderMetadata(
      id: 'inmet_ref',
      category: 'Referência de estações',
      name: 'INMET — Rede de Estações (base local)',
      docsUrl: 'https://portal.inmet.gov.br/manual',
      endpointPattern: 'Base estática calibrada (sem token público)',
      status: 'cached',
      lastSyncAt: 'referência local',
      isLiveSource: false,
    ),
    ApiProviderMetadata(
      id: 'embrapa_model',
      category: 'Agronomia & Balanço Hídrico',
      name: 'ET₀ / Balanço Hídrico (modelo local)',
      docsUrl: 'https://www.agritempo.gov.br/',
      endpointPattern: 'Cálculo local (Tetens + Stull 2011)',
      status: 'online',
      lastSyncAt: 'cálculo local',
      isLiveSource: false,
    ),
    ApiProviderMetadata(
      id: 'ibge_localidades',
      category: 'Malha territorial',
      name: 'IBGE Localidades',
      docsUrl: 'https://servicodados.ibge.gov.br/api/docs/localidades',
      endpointPattern: 'https://servicodados.ibge.gov.br/api/v1/localidades',
      status: 'online',
      lastSyncAt: 'aguardando',
      isLiveSource: true,
    ),
  ];

  static const List<InmetStationReference> inmetStations = [
    InmetStationReference(
      stationCode: 'A613',
      stationName: 'Santa Teresa — INMET',
      municipality: 'Santa Teresa',
      uf: 'ES',
      latitude: -19.9883,
      longitude: -40.5794,
    ),
    InmetStationReference(
      stationCode: 'A657',
      stationName: 'Marilândia / Colatina — INMET',
      municipality: 'São Roque do Canaã / Colatina',
      uf: 'ES',
      latitude: -19.4072,
      longitude: -40.5397,
    ),
    InmetStationReference(
      stationCode: 'A614',
      stationName: 'Linhares — INMET',
      municipality: 'Linhares',
      uf: 'ES',
      latitude: -19.3569,
      longitude: -40.0686,
    ),
    InmetStationReference(
      stationCode: 'A632',
      stationName: 'Venda Nova do Imigrante — INMET',
      municipality: 'Venda Nova do Imigrante',
      uf: 'ES',
      latitude: -20.3856,
      longitude: -41.1903,
    ),
    InmetStationReference(
      stationCode: 'A616',
      stationName: 'São Mateus — INMET',
      municipality: 'São Mateus',
      uf: 'ES',
      latitude: -18.7131,
      longitude: -39.8586,
    ),
    InmetStationReference(
      stationCode: 'A623',
      stationName: 'Nova Venécia — INMET',
      municipality: 'Nova Venécia',
      uf: 'ES',
      latitude: -18.7119,
      longitude: -40.4008,
    ),
    InmetStationReference(
      stationCode: 'A612',
      stationName: 'Vitória — INMET',
      municipality: 'Vitória',
      uf: 'ES',
      latitude: -20.2708,
      longitude: -40.3061,
    ),
    InmetStationReference(
      stationCode: 'A633',
      stationName: 'Afonso Cláudio — INMET',
      municipality: 'Afonso Cláudio',
      uf: 'ES',
      latitude: -20.1042,
      longitude: -41.1069,
    ),
    InmetStationReference(
      stationCode: 'A617',
      stationName: 'Alegre / Cachoeiro — INMET',
      municipality: 'Alegre',
      uf: 'ES',
      latitude: -20.7506,
      longitude: -41.4889,
    ),
    InmetStationReference(
      stationCode: 'A615',
      stationName: 'Alfredo Chaves — INMET',
      municipality: 'Alfredo Chaves',
      uf: 'ES',
      latitude: -20.6361,
      longitude: -40.7417,
    ),
    InmetStationReference(
      stationCode: 'A534',
      stationName: 'Aimorés / Baixo Guandu — INMET',
      municipality: 'Aimorés',
      uf: 'MG',
      latitude: -19.5328,
      longitude: -41.0908,
    ),
    InmetStationReference(
      stationCode: 'A901',
      stationName: 'Sorriso — INMET',
      municipality: 'Sorriso',
      uf: 'MT',
      latitude: -12.5425,
      longitude: -55.7211,
    ),
  ];

  /// Estacoes mais proximas, com a distancia em km.
  static List<({InmetStationReference station, double distanceKm})>
      nearestInmetStations({
    required double latitude,
    required double longitude,
    int limit = 4,
  }) {
    final items = [
      for (final st in inmetStations)
        (
          station: st,
          distanceKm: InputSanitizer.haversineKm(
            latitude,
            longitude,
            st.latitude,
            st.longitude,
          ),
        ),
    ]..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return items.take(limit).toList(growable: false);
  }
}
