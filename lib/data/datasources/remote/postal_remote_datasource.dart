import '../../../core/config/app_env.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../core/utils/result.dart';
import '../../models/geo_models.dart';

/// DataSource remoto de CEP (BrasilAPI v2 + ViaCEP), geocodificacao reversa
/// (Nominatim com User-Agent explicito) e fallback opt-in por IP.
/// Espelha `ManejoCerto/src/core/postal/postalDatabase.ts`.
class PostalRemoteDataSource {
  PostalRemoteDataSource(this._client);

  final AppDioClient _client;

  static const Map<String, String> _nominatimHeaders = {
    'User-Agent': 'ManejoCertoApp/0.1 (${AppEnv.webBaseUrl})',
    'Accept-Language': 'pt-BR',
  };

  Future<Result<Map<String, dynamic>>> fetchBrasilApiCep(String cleanDigits) async {
    final res = await _client.getJsonWithRetry(
      'https://brasilapi.com.br/api/cep/v2/$cleanDigits',
      timeout: const Duration(seconds: 5),
      maxAttempts: 1,
    );
    return switch (res) {
      Success(:final value) when value is Map<String, dynamic> => Success(value),
      Success() => const Failure(
          AppFailure(kind: AppFailureKind.server, message: 'Resposta CEP inválida.'),
        ),
      Failure(:final error) => Failure(error),
    };
  }

  Future<Result<Map<String, dynamic>>> fetchViaCep(String cleanDigits) async {
    final res = await _client.getJsonWithRetry(
      'https://viacep.com.br/ws/$cleanDigits/json/',
      timeout: const Duration(seconds: 5),
      maxAttempts: 1,
    );
    return switch (res) {
      Success(:final value) when value is Map<String, dynamic> =>
        value['erro'] == true
            ? const Failure(
                AppFailure(
                  kind: AppFailureKind.validation,
                  message: 'CEP não encontrado no ViaCEP.',
                ),
              )
            : Success(value),
      Success() => const Failure(
          AppFailure(kind: AppFailureKind.server, message: 'Resposta ViaCEP inválida.'),
        ),
      Failure(:final error) => Failure(error),
    };
  }

  Future<Result<ReverseGeocodeResult>> reverseGeocodeNominatim({
    required double latitude,
    required double longitude,
    PostalCodeEntry? nearestLocal,
  }) async {
    final url =
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$latitude&lon=$longitude&accept-language=pt-BR&zoom=16';
    final res = await _client.getJsonWithRetry(
      url,
      timeout: const Duration(milliseconds: 5500),
      headers: _nominatimHeaders,
      maxAttempts: 1,
    );
    if (res is Failure<Object?>) return Failure(res.error);

    final raw = (res as Success<Object?>).value;
    if (raw is! Map<String, dynamic>) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.server,
          message: 'Resposta inválida da geocodificação reversa.',
        ),
      );
    }

    final addr = raw['address'] is Map<String, dynamic>
        ? raw['address'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final city = (addr['city'] ??
            addr['town'] ??
            addr['village'] ??
            addr['municipality'] ??
            addr['city_district'] ??
            nearestLocal?.city)
        ?.toString();
    final state = InputSanitizer.normalizeBrazilianUf(
      addr['state']?.toString(),
      isoCode: addr['ISO3166-2-lvl4']?.toString(),
    );
    final resolvedState =
        state.isNotEmpty ? state : nearestLocal?.stateUf;
    final neighborhood = (addr['suburb'] ??
            addr['neighbourhood'] ??
            addr['quarter'] ??
            addr['hamlet'] ??
            addr['county'] ??
            nearestLocal?.neighborhood)
        ?.toString();
    final street = (addr['road'] ??
            addr['pedestrian'] ??
            addr['path'] ??
            (city != null ? 'Zona Rural · $city' : nearestLocal?.street))
        ?.toString();
    final rawPostcode =
        addr['postcode'] != null ? InputSanitizer.sanitizeCep(addr['postcode']) : '';
    final cep = rawPostcode.length >= 9
        ? rawPostcode
        : (nearestLocal != null &&
                InputSanitizer.normalizeSearchText(nearestLocal.city) ==
                    InputSanitizer.normalizeSearchText(city)
            ? nearestLocal.cep
            : null);

    return Success(
      ReverseGeocodeResult(
        city: city,
        stateUf: resolvedState,
        neighborhood: neighborhood,
        street: street,
        cep: cep,
        source: 'nominatim',
      ),
    );
  }

  /// Fallback aproximado por IP (usar apenas mediante opt-in explicito do usuario).
  Future<Result<DetectedCoordinatesResult>> detectByIp() async {
    for (final url in const ['https://ipwho.is/', 'https://ipapi.co/json/']) {
      final res = await _client.getJsonWithRetry(
        url,
        timeout: const Duration(seconds: 4),
        maxAttempts: 1,
      );
      if (res is! Success<Object?>) continue;
      final data = res.value;
      if (data is! Map<String, dynamic>) continue;
      if (data['success'] == false) continue;
      final lat = InputSanitizer.parseDouble(data['latitude']);
      final lon = InputSanitizer.parseDouble(data['longitude']);
      if (!InputSanitizer.isValidCoordinates(lat, lon)) continue;
      final postalRaw = data['postal']?.toString();
      return Success(
        DetectedCoordinatesResult(
          latitude: (lat! * 10000).round() / 10000,
          longitude: (lon! * 10000).round() / 10000,
          city: data['city']?.toString(),
          stateUf: InputSanitizer.normalizeBrazilianUf(
            data['region_code']?.toString(),
          ),
          cep: postalRaw != null ? InputSanitizer.sanitizeCep(postalRaw) : null,
          source: 'ip',
        ),
      );
    }
    return const Failure(
      AppFailure(
        kind: AppFailureKind.unknown,
        message: 'Não foi possível estimar a localização por IP.',
      ),
    );
  }
}
