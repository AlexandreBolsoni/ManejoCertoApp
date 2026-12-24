import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/app_logger.dart';
import '../utils/result.dart';
import 'network_providers.dart';

/// Cliente HTTP base (`dio`) com timeouts curtos para redes rurais,
/// falha rapida quando offline e medicao automatica de latencia.
class AppDioClient {
  AppDioClient({
    required this._dio,
    required this.isOnline,
    required this.onLatencyRecorded,
  }) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (!isOnline()) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
                message: 'Dispositivo sem conexão de rede (offline).',
              ),
            );
            return;
          }
          options.extra['_mcStartMs'] = DateTime.now().millisecondsSinceEpoch;
          handler.next(options);
        },
        onResponse: (response, handler) {
          final started = response.requestOptions.extra['_mcStartMs'];
          if (started is int) {
            final elapsed = DateTime.now().millisecondsSinceEpoch - started;
            onLatencyRecorded(elapsed, timedOut: false);
          }
          handler.next(response);
        },
        onError: (error, handler) {
          final started = error.requestOptions.extra['_mcStartMs'];
          final timedOut = error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout ||
              error.type == DioExceptionType.sendTimeout;
          if (started is int) {
            final elapsed = DateTime.now().millisecondsSinceEpoch - started;
            onLatencyRecorded(elapsed, timedOut: timedOut);
          } else if (timedOut) {
            onLatencyRecorded(8000, timedOut: true);
          }
          AppLogger.warn(
            'Dio',
            'Falha HTTP ${error.requestOptions.uri.host} (${error.type.name})',
          );
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final bool Function() isOnline;
  final void Function(int durationMs, {bool timedOut}) onLatencyRecorded;

  Dio get raw => _dio;

  /// Executa GET JSON com retry controlado, backoff + jitter e respeito a `Retry-After`.
  Future<Result<Object?>> getJsonWithRetry(
    String url, {
    Duration timeout = const Duration(seconds: 8),
    Map<String, String>? headers,
    int maxAttempts = 2,
    CancelToken? cancelToken,
  }) async {
    final random = math.Random();
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final response = await _dio.get<Object?>(
          url,
          cancelToken: cancelToken,
          options: Options(
            responseType: ResponseType.json,
            sendTimeout: timeout,
            receiveTimeout: timeout,
            headers: headers,
          ),
        );
        return Success(response.data);
      } catch (error) {
        final failure = mapError(error);
        final shouldRetry = attempt < maxAttempts &&
            failure.isTransient &&
            failure.kind != AppFailureKind.offline &&
            failure.kind != AppFailureKind.rateLimited;
        if (!shouldRetry) {
          return Failure(failure);
        }
        final baseMs = 350 * (1 << (attempt - 1));
        final jitterMs = random.nextInt(250);
        await Future<void>.delayed(Duration(milliseconds: baseMs + jitterMs));
      }
    }
    return const Failure(
      AppFailure(
        kind: AppFailureKind.unknown,
        message: 'Não foi possível concluir a requisição.',
      ),
    );
  }

  AppFailure mapError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        return AppFailure(
          kind: AppFailureKind.unauthorized,
          message: 'Acesso não autorizado pelo servidor.',
          statusCode: status,
        );
      }
      if (status == 429) {
        final retryAfterHeader = error.response?.headers.value('retry-after');
        return AppFailure(
          kind: AppFailureKind.rateLimited,
          message: 'Muitas solicitações ao servidor. Tente novamente em instantes.',
          statusCode: 429,
          retryAfterSeconds: int.tryParse(retryAfterHeader ?? ''),
        );
      }
      if (status != null && status >= 500) {
        return AppFailure(
          kind: AppFailureKind.server,
          message: 'Serviço temporariamente indisponível.',
          statusCode: status,
        );
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return const AppFailure(
          kind: AppFailureKind.timeout,
          message: 'Tempo de resposta esgotado na conexão atual.',
        );
      }
      if (error.type == DioExceptionType.connectionError) {
        return const AppFailure(
          kind: AppFailureKind.offline,
          message: 'Sem conexão com a internet. Exibindo dados salvos.',
        );
      }
    }
    return const AppFailure(
      kind: AppFailureKind.unknown,
      message: 'Não foi possível concluir a comunicação agora.',
    );
  }
}

final appDioClientProvider = Provider<AppDioClient>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 9),
      sendTimeout: const Duration(seconds: 8),
      headers: const {'Accept': 'application/json'},
    ),
  );
  ref.onDispose(dio.close);

  return AppDioClient(
    dio: dio,
    isOnline: () => ref.read(networkQualityProvider).isOnline,
    onLatencyRecorded: (durationMs, {bool timedOut = false}) {
      ref
          .read(networkQualityProvider.notifier)
          .recordRequestLatency(durationMs, timedOut: timedOut);
    },
  );
});
