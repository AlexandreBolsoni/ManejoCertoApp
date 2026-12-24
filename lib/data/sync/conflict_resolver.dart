import '../../core/config/cache_policies.dart';
import '../models/alert_models.dart';

/// Resolucao deterministica de conflitos travada em **Q6** (`MIGRATION_BLUEPRINT.md` §6.6 e §9).
class ConflictResolver {
  const ConflictResolver._();

  /// Uniao de conjuntos para `alert_actions` (`isRead` / `isResolved` / `isDeleted`).
  /// Tombstone de exclusao respeita TTL de 3 dias (`CachePolicies.alertDeleteTombstoneTtl`).
  static AlertActionRecord mergeAlertActions({
    required AlertActionRecord local,
    required AlertActionRecord remote,
    DateTime? nowUtc,
  }) {
    final now = nowUtc ?? DateTime.now().toUtc();
    bool isActiveTombstone(AlertActionRecord record) {
      if (!record.isDeleted) return false;
      final deletedAt = record.deletedAtUtc;
      if (deletedAt == null) return true;
      return now.difference(deletedAt) <= CachePolicies.alertDeleteTombstoneTtl;
    }

    final localDel = isActiveTombstone(local);
    final remoteDel = isActiveTombstone(remote);
    final isDeleted = localDel || remoteDel;

    DateTime? deletedAt;
    if (localDel && remoteDel) {
      final l = local.deletedAtUtc;
      final r = remote.deletedAtUtc;
      if (l != null && r != null) {
        deletedAt = l.isAfter(r) ? l : r;
      } else {
        deletedAt = l ?? r;
      }
    } else if (localDel) {
      deletedAt = local.deletedAtUtc;
    } else if (remoteDel) {
      deletedAt = remote.deletedAtUtc;
    }

    final updatedAt = local.updatedAtUtc.isAfter(remote.updatedAtUtc)
        ? local.updatedAtUtc
        : remote.updatedAtUtc;

    return AlertActionRecord(
      accountId: local.accountId,
      alertId: local.alertId,
      isRead: local.isRead || remote.isRead,
      isResolved: local.isResolved || remote.isResolved,
      isDeleted: isDeleted,
      deletedAtUtc: deletedAt,
      updatedAtUtc: updatedAt,
      syncStatus: local.syncStatus == 'pending' ? 'pending' : 'synced',
    );
  }

  /// Last-Write-Wins deterministico por (`updatedAtUtc`, `deviceId`) quando nao ha
  /// mutacao local pendente. Se `localHasPendingWrite` for true, local sempre vence.
  static bool shouldApplyRemote({
    required bool localHasPendingWrite,
    required DateTime? localUpdatedAtUtc,
    required String? localDeviceId,
    required DateTime? remoteUpdatedAtUtc,
    required String? remoteDeviceId,
  }) {
    if (localHasPendingWrite) return false;
    if (remoteUpdatedAtUtc == null) return false;
    if (localUpdatedAtUtc == null) return true;

    final diff = remoteUpdatedAtUtc.compareTo(localUpdatedAtUtc);
    if (diff > 0) return true;
    if (diff < 0) return false;

    // Desempate deterministico lexicografico pelo deviceId
    final rDev = remoteDeviceId ?? '';
    final lDev = localDeviceId ?? '';
    return rDev.compareTo(lDev) > 0;
  }
}
