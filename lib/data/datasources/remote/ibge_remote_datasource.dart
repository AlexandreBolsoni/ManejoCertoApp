import '../../../core/network/dio_client.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../core/utils/result.dart';
import '../../models/geo_models.dart';

/// DataSource remoto da malha territorial IBGE Localidades.
/// Espelha `ManejoCerto/src/core/geo/ibgeTerritory.service.ts:240-317`.
class IbgeRemoteDataSource {
  IbgeRemoteDataSource(this._client);

  final AppDioClient _client;

  Future<Result<IbgeUfTerritoryRecord>> fetchUfTerritory(String stateUf) async {
    final uf = InputSanitizer.normalizeBrazilianUf(stateUf);
    if (uf.isEmpty) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'UF inválida para consulta no IBGE.',
        ),
      );
    }

    final url =
        'https://servicodados.ibge.gov.br/api/v1/localidades/estados/${Uri.encodeComponent(uf)}/municipios';
    final res = await _client.getJsonWithRetry(
      url,
      timeout: const Duration(seconds: 8),
    );
    if (res is Failure<Object?>) return Failure(res.error);

    final rawList = (res as Success<Object?>).value;
    if (rawList is! List || rawList.isEmpty) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.server,
          message: 'Resposta vazia da API de Localidades do IBGE.',
        ),
      );
    }

    final byIbge = <String, IbgeMunicipalityTerritory>{};
    final byNormalizedName = <String, int>{};
    final microMembers = <String, List<int>>{};
    final mesoMembers = <String, List<int>>{};

    for (final item in rawList) {
      if (item is! Map<String, dynamic>) continue;
      final code = InputSanitizer.parseInt(item['id']);
      final name = InputSanitizer.sanitizePlainText(item['nome'], maxLength: 100);
      if (code == null || code < 1000000 || name.isEmpty) continue;

      final normName = InputSanitizer.normalizeSearchText(name);
      final micro = item['microrregiao'] is Map<String, dynamic>
          ? item['microrregiao'] as Map<String, dynamic>
          : null;
      final meso = micro?['mesorregiao'] is Map<String, dynamic>
          ? micro!['mesorregiao'] as Map<String, dynamic>
          : null;

      final microId = InputSanitizer.parseInt(micro?['id']);
      final mesoId = InputSanitizer.parseInt(meso?['id']);

      final territory = IbgeMunicipalityTerritory(
        ibgeCode: code,
        name: name,
        normalizedName: normName,
        uf: uf,
        microregionId: microId,
        microregionName: micro?['nome']?.toString().trim(),
        mesoregionId: mesoId,
        mesoregionName: meso?['nome']?.toString().trim(),
      );

      byIbge['$code'] = territory;
      if (normName.isNotEmpty) {
        byNormalizedName[normName] = code;
      }
      if (microId != null) {
        microMembers.putIfAbsent('$microId', () => []).add(code);
      }
      if (mesoId != null) {
        mesoMembers.putIfAbsent('$mesoId', () => []).add(code);
      }
    }

    return Success(
      IbgeUfTerritoryRecord(
        uf: uf,
        cachedAtUtc: DateTime.now().toUtc(),
        byIbge: byIbge,
        byNormalizedName: byNormalizedName,
        microregionMembers: microMembers,
        mesoregionMembers: mesoMembers,
      ),
    );
  }
}
