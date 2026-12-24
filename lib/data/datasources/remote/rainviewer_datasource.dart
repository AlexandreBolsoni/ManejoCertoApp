import '../../../core/network/dio_client.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../core/utils/result.dart';
import '../../models/weather_models.dart';

/// DataSource remoto do RainViewer (`weather-maps.json`).
/// Espelha `weatherProviders.api.ts:2015-2136`.
class RainViewerDataSource {
  RainViewerDataSource(this._client);

  final AppDioClient _client;

  Future<Result<LiveRadarTimeline>> fetchTimeline() async {
    final res = await _client.getJsonWithRetry(
      'https://api.rainviewer.com/public/weather-maps.json',
      timeout: const Duration(seconds: 7),
    );
    if (res is Failure<Object?>) return Failure(res.error);

    final raw = (res as Success<Object?>).value;
    if (raw is! Map<String, dynamic>) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.server,
          message: 'Resposta inválida da API RainViewer.',
        ),
      );
    }

    final host = (raw['host'] ?? 'https://tilecache.rainviewer.com').toString();
    final radar = raw['radar'] is Map<String, dynamic>
        ? raw['radar'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final satellite = raw['satellite'] is Map<String, dynamic>
        ? raw['satellite'] as Map<String, dynamic>
        : const <String, dynamic>{};

    List<LiveRadarFrame> parseList(
      Object? source, {
      required int takeCount,
      required bool fromEnd,
      required bool isForecast,
    }) {
      if (source is! List || source.isEmpty) return const [];
      final maps = source.whereType<Map<String, dynamic>>().toList(growable: false);
      if (maps.isEmpty) return const [];
      final selected = fromEnd
          ? (maps.length > takeCount ? maps.sublist(maps.length - takeCount) : maps)
          : (maps.length > takeCount ? maps.sublist(0, takeCount) : maps);

      final result = <LiveRadarFrame>[];
      for (var i = 0; i < selected.length; i++) {
        final item = selected[i];
        final timeSec = InputSanitizer.parseInt(item['time']);
        final path = (item['path'] ?? '').toString().trim();
        if (timeSec == null || path.isEmpty) continue;
        final label = isForecast
            ? '+${(i + 1) * 10} min'
            : (i == selected.length - 1 ? 'Agora' : _formatBrtClock(timeSec));
        result.add(
          LiveRadarFrame(
            timeEpochSec: timeSec,
            path: path,
            label: label,
            isForecast: isForecast,
          ),
        );
      }
      return result;
    }

    final pastFrames = parseList(
      radar['past'],
      takeCount: 3,
      fromEnd: true,
      isForecast: false,
    );
    final nowcastFrames = parseList(
      radar['nowcast'],
      takeCount: 2,
      fromEnd: false,
      isForecast: true,
    );
    final satFrames = parseList(
      satellite['infrared'],
      takeCount: 5,
      fromEnd: true,
      isForecast: false,
    );

    return Success(
      LiveRadarTimeline(
        host: host,
        frames: [...pastFrames, ...nowcastFrames],
        satelliteFrames: satFrames,
        isLive: pastFrames.isNotEmpty || nowcastFrames.isNotEmpty,
        fetchedAtUtc: DateTime.now().toUtc(),
      ),
    );
  }

  String _formatBrtClock(int epochSec) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochSec * 1000, isUtc: true)
        .subtract(const Duration(hours: 3));
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
