import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../core/agronomy/irrigation_level2_models.dart';
import '../local/app_database.dart';

/// Repositorio offline-first do perfil agronomico e historico de regas
/// da **Irrigacao Nivel 2 (FAO-56)** usando `PreferencesDao` (zero migracao de schema).
class IrrigationLevel2Repository {
  IrrigationLevel2Repository(this._db, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  static const String _profileScope = 'irrigation_l2_profile_v1';
  static const String _eventsScope = 'irrigation_l2_events_v1';

  final AppDatabase _db;
  final Uuid _uuid;

  String _scopedKey(String accountId, String locationId) =>
      '${accountId}_$locationId';

  Stream<IrrigationFieldProfile?> watchProfile({
    required String accountId,
    required String locationId,
  }) {
    final key = _scopedKey(accountId, locationId);
    return _db.preferencesDao.watchEntry(_profileScope, key).map((row) {
      if (row == null || row.valueJson.trim().isEmpty) return null;
      try {
        final decoded = jsonDecode(row.valueJson);
        if (decoded is Map<String, dynamic>) {
          return IrrigationFieldProfile.tryFromJson(decoded);
        }
      } catch (_) {}
      return null;
    });
  }

  Future<IrrigationFieldProfile?> getProfile({
    required String accountId,
    required String locationId,
  }) async {
    final row = await _db.preferencesDao.getEntry(
      _profileScope,
      _scopedKey(accountId, locationId),
    );
    if (row == null || row.valueJson.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(row.valueJson);
      if (decoded is Map<String, dynamic>) {
        return IrrigationFieldProfile.tryFromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveProfile({
    required String accountId,
    required IrrigationFieldProfile profile,
  }) {
    return _db.preferencesDao.upsertEntry(
      scope: _profileScope,
      key: _scopedKey(accountId, profile.locationId),
      valueJson: jsonEncode(profile.toJson()),
    );
  }

  Stream<List<IrrigationAppliedEvent>> watchRecentEvents({
    required String accountId,
    required String locationId,
  }) {
    final key = _scopedKey(accountId, locationId);
    return _db.preferencesDao.watchEntry(_eventsScope, key).map((row) {
      return _decodeEvents(row?.valueJson);
    });
  }

  Future<List<IrrigationAppliedEvent>> getRecentEvents({
    required String accountId,
    required String locationId,
  }) async {
    final row = await _db.preferencesDao.getEntry(
      _eventsScope,
      _scopedKey(accountId, locationId),
    );
    return _decodeEvents(row?.valueJson);
  }

  Future<IrrigationAppliedEvent> recordIrrigation({
    required String accountId,
    required String locationId,
    required double grossDepthMm,
    required double systemEfficiency,
    DateTime? appliedAtUtc,
    String note = '',
  }) async {
    final now = (appliedAtUtc ?? DateTime.now()).toUtc();
    final existing = await getRecentEvents(
      accountId: accountId,
      locationId: locationId,
    );
    final event = IrrigationAppliedEvent(
      id: _uuid.v4(),
      locationId: locationId,
      appliedAtUtc: now,
      grossDepthMm: (grossDepthMm * 10).round() / 10,
      systemEfficiency: systemEfficiency.clamp(0.45, 0.98),
      note: note.trim(),
    );
    final cutoff = now.subtract(const Duration(days: 30));
    final updated = [
      event,
      ...existing.where((e) => e.appliedAtUtc.isAfter(cutoff)),
    ]..sort((a, b) => b.appliedAtUtc.compareTo(a.appliedAtUtc));

    await _db.preferencesDao.upsertEntry(
      scope: _eventsScope,
      key: _scopedKey(accountId, locationId),
      valueJson: jsonEncode(updated.take(40).map((e) => e.toJson()).toList()),
    );
    return event;
  }

  Future<void> deleteIrrigationEvent({
    required String accountId,
    required String locationId,
    required String eventId,
  }) async {
    final existing = await getRecentEvents(
      accountId: accountId,
      locationId: locationId,
    );
    final updated = existing.where((e) => e.id != eventId).toList(growable: false);
    await _db.preferencesDao.upsertEntry(
      scope: _eventsScope,
      key: _scopedKey(accountId, locationId),
      valueJson: jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  static List<IrrigationAppliedEvent> _decodeEvents(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return const [];
      final out = decoded
          .whereType<Map<String, dynamic>>()
          .map(IrrigationAppliedEvent.tryFromJson)
          .whereType<IrrigationAppliedEvent>()
          .toList();
      out.sort((a, b) => b.appliedAtUtc.compareTo(a.appliedAtUtc));
      return List.unmodifiable(out);
    } catch (_) {
      return const [];
    }
  }
}
