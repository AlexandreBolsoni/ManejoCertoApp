/// Tipo de resultado explicito para evitar excecoes silenciosas e defaults ficticios.
sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.error);
  final AppFailure error;
}

/// Categorias de erro de dominio/infraestrutura.
enum AppFailureKind {
  offline,
  timeout,
  rateLimited,
  server,
  validation,
  storage,
  unauthorized,
  unknown,
}

/// Representacao tipada e segura de falha para apresentacao na UI.
class AppFailure {
  const AppFailure({
    required this.kind,
    required this.message,
    this.statusCode,
    this.retryAfterSeconds,
  });

  final AppFailureKind kind;
  final String message;
  final int? statusCode;
  final int? retryAfterSeconds;

  bool get isTransient =>
      kind == AppFailureKind.offline ||
      kind == AppFailureKind.timeout ||
      kind == AppFailureKind.rateLimited ||
      kind == AppFailureKind.server;
}
