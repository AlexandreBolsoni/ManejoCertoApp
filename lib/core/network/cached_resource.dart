import 'package:flutter/foundation.dart';

import '../utils/result.dart';

/// Origem transparente de todo dado exibido no app (Q4 + §6.1 do blueprint).
enum DataOrigin {
  live('Ao vivo'),
  cache('Cache local'),
  staleCache('Cache desatualizado'),
  localReference('Referência local'),
  estimatedModel('Estimativa local'),
  unavailable('Indisponível');

  const DataOrigin(this.label);
  final String label;
}

/// Envelope padrao de leitura offline-first: sempre expoe origem, frescor e erro.
@immutable
class CachedResource<T> {
  const CachedResource({
    required this.data,
    required this.origin,
    this.fetchedAtUtc,
    this.validUntilUtc,
    this.isRefreshing = false,
    this.lastError,
  });

  final T? data;
  final DataOrigin origin;
  final DateTime? fetchedAtUtc;
  final DateTime? validUntilUtc;
  final bool isRefreshing;
  final AppFailure? lastError;

  bool get hasData => data != null;

  bool isStale({DateTime? nowUtc}) {
    final expiry = validUntilUtc;
    if (expiry == null) return origin == DataOrigin.staleCache;
    return (nowUtc ?? DateTime.now().toUtc()).isAfter(expiry);
  }

  CachedResource<T> copyWith({
    T? data,
    DataOrigin? origin,
    DateTime? fetchedAtUtc,
    DateTime? validUntilUtc,
    bool? isRefreshing,
    AppFailure? lastError,
    bool clearError = false,
  }) {
    return CachedResource<T>(
      data: data ?? this.data,
      origin: origin ?? this.origin,
      fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
      validUntilUtc: validUntilUtc ?? this.validUntilUtc,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}
