import '../../../core/network/dio_client.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../core/utils/result.dart';
import '../../models/alert_models.dart';

/// DataSource remoto de alertas oficiais (`radarmeteorologico.com.br/api/v1/alertas?uf=XX`).
/// Espelha `weatherProviders.api.ts:766-878`.
class OfficialAlertsDataSource {
  OfficialAlertsDataSource(this._client);

  final AppDioClient _client;

  Future<Result<List<OfficialCivilDefenseAlert>>> fetchAlertsForUf(
    String stateUf, {
    DateTime? nowUtc,
  }) async {
    final uf = InputSanitizer.normalizeBrazilianUf(stateUf);
    if (uf.isEmpty) {
      return const Success([]);
    }

    final url =
        'https://radarmeteorologico.com.br/api/v1/alertas?uf=${Uri.encodeQueryComponent(uf)}';
    final res = await _client.getJsonWithRetry(
      url,
      timeout: const Duration(seconds: 7),
    );
    if (res is Failure<Object?>) return Failure(res.error);

    final raw = (res as Success<Object?>).value;
    if (raw is! Map<String, dynamic>) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.server,
          message: 'Formato inesperado no serviço de alertas.',
        ),
      );
    }

    final rootSource = (raw['fonte'] ?? 'INMET').toString();
    final rootUpdatedAt =
        (raw['atualizado_em'] ?? raw['updated_at'] ?? '').toString();
    final list = raw['alertas'] is List ? raw['alertas'] as List : const <Object?>[];
    final refNow = nowUtc ?? DateTime.now().toUtc();

    final parsed = <OfficialCivilDefenseAlert>[];
    for (final entry in list) {
      if (entry is! Map<String, dynamic>) continue;
      final alert = OfficialCivilDefenseAlert.tryFromApiJson(
        entry,
        rootSource: rootSource,
        rootUpdatedAt: rootUpdatedAt,
        nowUtc: refNow,
      );
      if (alert != null) parsed.add(alert);
    }

    return Success(parsed);
  }
}
